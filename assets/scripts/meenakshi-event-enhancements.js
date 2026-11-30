(() => {
  function cleanup() {
    const trailingSelectors = [
      '[data-framer-name="PAGE 7"]',
      '.framer-131l9v1',
      '.framer-s1eh8d',
      '[data-framer-name="ARTFUL INVITES DESIGN"]',
      '[data-framer-name*="Artful Invites" i]',
      '.framer-drjap9-container'
    ];

    trailingSelectors.forEach(selector => {
      document.querySelectorAll(selector).forEach(el => {
        el.style.setProperty('display', 'none', 'important');
        el.style.setProperty('height', '0px', 'important');
        el.style.setProperty('visibility', 'hidden', 'important');
        el.remove();
      });
    });

    const mainFrame = document.querySelector('.framer-ji2yub');
    if (mainFrame) {
      mainFrame.style.setProperty('height', 'auto', 'important');
      mainFrame.style.setProperty('min-height', '0', 'important');
      mainFrame.style.setProperty('max-height', 'none', 'important');
      mainFrame.style.setProperty('background-color', 'transparent', 'important');
    }

    const main = document.getElementById('main');
    if (main) {
      main.style.setProperty('height', 'auto', 'important');
      main.style.setProperty('min-height', '0', 'important');
      main.style.setProperty('max-height', 'none', 'important');
    }
  }

  const observer = new MutationObserver(cleanup);
  observer.observe(document.documentElement, { childList: true, subtree: true });

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', cleanup, { once: true });
  }

  cleanup();
  setTimeout(cleanup, 200);
  setTimeout(cleanup, 600);
  setTimeout(cleanup, 1500);
  setTimeout(cleanup, 3500);
  setTimeout(() => observer.disconnect(), 15000);
})();
