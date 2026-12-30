(() => {
  const ICONS = {
    dark: chrome.runtime.getURL("icons/ytmusic-dark.png"),
    light: chrome.runtime.getURL("icons/ytmusic-light.png"),
  };

  const THEME_COLORS = {
    dark: "#151A22",
    light: "#E7E0D2",
  };

  const mq = window.matchMedia("(prefers-color-scheme: light)");
  let manualOverride = null; // null = follow system prefers-color-scheme
  let currentMode = mq.matches ? "light" : "dark";
  let lastFaviconMode = null;

  function activeMode() {
    return manualOverride || (mq.matches ? "light" : "dark");
  }

  function applyThemeColor(mode) {
    const head = document.head;
    if (!head) return;
    const color = THEME_COLORS[mode] || THEME_COLORS.dark;
    const metas = head.querySelectorAll('meta[name="theme-color"]');
    if (metas.length === 0) {
      const meta = document.createElement("meta");
      meta.name = "theme-color";
      meta.content = color;
      meta.dataset.athenianThemeColor = "1";
      head.appendChild(meta);
    } else {
      metas.forEach((meta) => {
        if (meta.hasAttribute("media")) {
          meta.removeAttribute("media");
        }
        if (meta.content !== color) {
          meta.content = color;
        }
      });
    }
  }

  function applyFavicon(mode) {
    const head = document.head;
    if (!head) return;
    const iconUrl = ICONS[mode] || ICONS.dark;
    const links = head.querySelectorAll(
      'link[rel="icon"], link[rel="shortcut icon"], link[rel="apple-touch-icon"]'
    );
    if (links.length === 0) {
      ["32x32", "192x192"].forEach((sizes) => {
        const link = document.createElement("link");
        link.rel = "icon";
        link.type = "image/png";
        link.sizes = sizes;
        link.href = iconUrl;
        link.dataset.athenianIcon = "1";
        head.appendChild(link);
      });
    } else {
      links.forEach((link) => {
        if (link.href !== iconUrl) {
          link.type = "image/png";
          link.href = iconUrl;
        }
      });
    }
    lastFaviconMode = mode;
  }

  function updateBrandIcon(mode) {
    const navBar = document.querySelector("ytmusic-nav-bar");
    if (!navBar) return;

    const iconUrl = ICONS[mode] || ICONS.dark;

    // Update top-left Athenian Music medallion emblem beside the wordmark
    const leftHost =
      navBar.querySelector(".left-content a.ytmusic-nav-bar") ||
      navBar.querySelector(".left-content .logo-container") ||
      navBar.querySelector(".left-content");

    if (leftHost) {
      let emblem = navBar.querySelector("#athenian-ytm-emblem");
      if (!emblem) {
        emblem = document.createElement("img");
        emblem.id = "athenian-ytm-emblem";
        emblem.alt = "YouTube Music";
        emblem.src = iconUrl;
        emblem.style.cssText =
          "width:30px;height:30px;border-radius:50%;object-fit:contain;margin-right:8px;vertical-align:middle;flex-shrink:0;transition:filter 220ms ease;";
        const origLogo = leftHost.querySelector("img.logo, img");
        if (origLogo && origLogo !== emblem) {
          origLogo.style.setProperty("display", "none", "important");
        }
        leftHost.insertBefore(emblem, leftHost.firstChild);
      } else if (emblem.src !== iconUrl) {
        emblem.src = iconUrl;
      }
      // Hide YouTube Music default <picture> and red circle SVG icon inside logo link
      leftHost.querySelectorAll("picture").forEach((pic) => {
        pic.style.setProperty("display", "none", "important");
      });
      const logoSvgs = leftHost.querySelectorAll("svg");
      logoSvgs.forEach((svg) => {
        if (svg.querySelector('circle[fill="#FF0000"], circle[fill="#FF0033"], path[fill="#FF0000"]')) {
          svg.style.setProperty("display", "none", "important");
        }
      });
      if (!navBar.querySelector("#athenian-ytm-label")) {
        const lbl = document.createElement("span");
        lbl.id = "athenian-ytm-label";
        lbl.textContent = "MUSIC";
        lbl.style.cssText =
          "font-family:'Cinzel','EB Garamond',serif;font-size:15px;font-weight:700;letter-spacing:0.14em;color:var(--athenian-fg);vertical-align:middle;margin-right:8px;";
        emblem.insertAdjacentElement("afterend", lbl);
      }
    }

    // Add compact Sun/Moon manual toggle pill in top-right nav bar
    const rightContent = navBar.querySelector("#right-content, .right-content");
    if (rightContent) {
      let btn = navBar.querySelector("#athenian-mode-toggle");
      if (!btn) {
        btn = document.createElement("button");
        btn.id = "athenian-mode-toggle";
        btn.type = "button";
        btn.title = "Toggle Athenian Light / Dark Mode";
        btn.addEventListener("click", () => {
          const next = activeMode() === "light" ? "dark" : "light";
          manualOverride = next;
          applyMode(next, true);
        });
        rightContent.insertBefore(btn, rightContent.firstChild);
      }
      btn.textContent = mode === "light" ? "☀ LIGHT" : "☾ DARK";
    }
  }

  function runSweep(toLight) {
    if (!document.body) return;
    const prev = document.getElementById("athenian-ytm-sweep");
    if (prev) prev.remove();

    const wave = document.createElement("div");
    wave.id = "athenian-ytm-sweep";
    wave.className = toLight ? "sweep-to-light" : "sweep-to-dark";
    document.body.appendChild(wave);

    wave.addEventListener("animationend", () => wave.remove(), { once: true });
    window.setTimeout(() => wave.remove(), 750);
  }

  function applyMode(mode, animate) {
    const changed = mode !== currentMode;
    currentMode = mode;
    document.documentElement.dataset.athenianTheme = mode;
    if (animate && changed) {
      runSweep(mode === "light");
    }
    applyThemeColor(mode);
    applyFavicon(mode);
    updateBrandIcon(mode);
  }

  // Initial synchronous application at document_start to avoid flashes
  document.documentElement.dataset.athenianTheme = currentMode;

  mq.addEventListener("change", () => {
    // System theme flipped (e.g., Super + Shift + T) — follow desktop again
    manualOverride = null;
    applyMode(mq.matches ? "light" : "dark", true);
  });

  function setupObservers() {
    applyMode(activeMode(), false);

    if (document.head) {
      const headObs = new MutationObserver(() => {
        const mode = activeMode();
        const iconUrl = ICONS[mode] || ICONS.dark;
        const themeColor = THEME_COLORS[mode] || THEME_COLORS.dark;
        const link = document.head.querySelector('link[rel="icon"], link[rel="shortcut icon"]');
        if (!link || link.href !== iconUrl || lastFaviconMode !== mode) {
          applyFavicon(mode);
        }
        const meta = document.head.querySelector('meta[name="theme-color"]');
        if (!meta || meta.hasAttribute("media") || meta.content !== themeColor) {
          applyThemeColor(mode);
        }
      });
      headObs.observe(document.head, {
        childList: true,
        subtree: true,
        attributes: true,
        attributeFilter: ["href", "content"],
      });
    }

    const bodyObs = new MutationObserver(() => {
      if (
        !document.querySelector("#athenian-ytm-emblem") ||
        !document.querySelector("#athenian-mode-toggle")
      ) {
        updateBrandIcon(activeMode());
      }
    });
    if (document.body) {
      bodyObs.observe(document.body, { childList: true, subtree: true });
    }
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", setupObservers, { once: true });
  } else {
    setupObservers();
  }
})();
