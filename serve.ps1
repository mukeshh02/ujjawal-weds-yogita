param(
    [int]$Port = 3000,
    [string]$Root = $PSScriptRoot
)

if (-not $Root) { $Root = (Get-Location).Path }
$Root = [System.IO.Path]::GetFullPath($Root)

$mimeTypes = @{
    '.html'  = 'text/html; charset=utf-8'
    '.htm'   = 'text/html; charset=utf-8'
    '.css'   = 'text/css; charset=utf-8'
    '.js'    = 'application/javascript; charset=utf-8'
    '.mjs'   = 'application/javascript; charset=utf-8'
    '.json'  = 'application/json; charset=utf-8'
    '.woff2' = 'font/woff2'
    '.woff'  = 'font/woff'
    '.ttf'   = 'font/ttf'
    '.webp'  = 'image/webp'
    '.png'   = 'image/png'
    '.jpg'   = 'image/jpeg'
    '.jpeg'  = 'image/jpeg'
    '.gif'   = 'image/gif'
    '.svg'   = 'image/svg+xml'
    '.ico'   = 'image/x-icon'
    '.mp3'   = 'audio/mpeg'
    '.mp4'   = 'video/mp4'
    '.webm'  = 'video/webm'
    '.wasm'  = 'application/wasm'
    '.txt'   = 'text/plain; charset=utf-8'
    '.xml'   = 'application/xml; charset=utf-8'
}

$listener = New-Object System.Net.HttpListener
$prefix = "http://localhost:$Port/"
$listener.Prefixes.Add($prefix)
$listener.Start()
Write-Host "Serving '$Root' at $prefix"

try {
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response

        try {
            $urlPath = [System.Uri]::UnescapeDataString($request.Url.AbsolutePath)
            if ($urlPath -eq '/' -or $urlPath -eq '') {
                $urlPath = '/index.html'
            }

            $relPath = $urlPath.TrimStart('/').Replace('/', '\')
            $fullPath = [System.IO.Path]::GetFullPath((Join-Path $Root $relPath))

            if (-not $fullPath.StartsWith($Root, [System.StringComparison]::OrdinalIgnoreCase)) {
                $response.StatusCode = 403
                $response.Close()
                continue
            }

            if ((Test-Path $fullPath) -and (Get-Item $fullPath).PSIsContainer) {
                $fullPath = Join-Path $fullPath 'index.html'
            }

            if (-not (Test-Path $fullPath -PathType Leaf)) {
                $response.StatusCode = 404
                $bytes = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found: $urlPath")
                $response.ContentLength64 = $bytes.Length
                $response.OutputStream.Write($bytes, 0, $bytes.Length)
                $response.Close()
                continue
            }

            $ext = [System.IO.Path]::GetExtension($fullPath).ToLowerInvariant()
            $contentType = if ($mimeTypes.ContainsKey($ext)) { $mimeTypes[$ext] } else { 'application/octet-stream' }
            $response.ContentType = $contentType
            $response.AddHeader('Access-Control-Allow-Origin', '*')
            $response.AddHeader('Accept-Ranges', 'bytes')
            $response.AddHeader('Cache-Control', 'no-cache')

            $fileBytes = [System.IO.File]::ReadAllBytes($fullPath)
            $totalLen = $fileBytes.Length
            $rangeHeader = $request.Headers['Range']

            if ($rangeHeader -and $rangeHeader -match '^bytes=(\d*)-(\d*)$') {
                $start = if ($Matches[1] -ne '') { [int]$Matches[1] } else { 0 }
                $end = if ($Matches[2] -ne '') { [int]$Matches[2] } else { $totalLen - 1 }
                if ($start -ge $totalLen -or $end -ge $totalLen -or $start -gt $end) {
                    $response.StatusCode = 416
                    $response.AddHeader('Content-Range', "bytes */$totalLen")
                    $response.Close()
                    continue
                }
                $len = $end - $start + 1
                $response.StatusCode = 206
                $response.AddHeader('Content-Range', "bytes $start-$end/$totalLen")
                $response.ContentLength64 = $len
                $response.OutputStream.Write($fileBytes, $start, $len)
            } else {
                $response.StatusCode = 200
                $response.ContentLength64 = $totalLen
                $response.OutputStream.Write($fileBytes, 0, $totalLen)
            }
        } catch {
            try { $response.StatusCode = 500 } catch {}
        } finally {
            try { $response.OutputStream.Close() } catch {}
            try { $response.Close() } catch {}
        }
    }
} finally {
    $listener.Stop()
    $listener.Close()
}
