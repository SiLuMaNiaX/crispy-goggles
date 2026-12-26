/* Behaviour for theme toggle, tabs and dialogs. No dependencies. Load with defer or at the end of <body>. */
(() => {
  const root = document.documentElement;
  const KEY = "ui-theme";
  const store = {
    get() { try { return localStorage.getItem(KEY); } catch { return null; } },
    set(v) { try { localStorage.setItem(KEY, v); } catch { /* storage blocked: theme lasts for this page only */ } },
  };
  const saved = store.get();
  if (saved === "light" || saved === "dark") root.dataset.theme = saved;

  const isDark = () => root.dataset.theme
    ? root.dataset.theme === "dark"
    : matchMedia("(prefers-color-scheme: dark)").matches;

  function selectTab(tab, focus) {
    for (const t of tab.closest('[role="tablist"]').querySelectorAll('[role="tab"]')) {
      const on = t === tab;
      t.setAttribute("aria-selected", String(on));
      t.tabIndex = on ? 0 : -1;
      const panel = document.getElementById(t.getAttribute("aria-controls"));
      if (panel) panel.hidden = !on;
    }
    if (focus) tab.focus();
  }

  document.addEventListener("click", (e) => {
    if (!(e.target instanceof Element)) return;
    if (e.target.closest("[data-ui-theme-toggle]")) {
      root.dataset.theme = isDark() ? "light" : "dark";
      store.set(root.dataset.theme);
      return;
    }
    const opener = e.target.closest("[data-ui-open]");
    if (opener) {
      const dialog = document.getElementById(opener.dataset.uiOpen);
      if (dialog && !dialog.open) {
        dialog.showModal();
        dialog.dispatchEvent(new CustomEvent("ui:open"));
      }
      return;
    }
    const tab = e.target.closest('.ui-tab[role="tab"]');
    if (tab) selectTab(tab);
  });

  document.addEventListener("keydown", (e) => {
    const tab = e.target instanceof Element && e.target.closest('.ui-tab[role="tab"]');
    if (!tab) return;
    const tabs = [...tab.closest('[role="tablist"]').querySelectorAll('[role="tab"]:not(:disabled)')];
    const i = tabs.indexOf(tab);
    const next = { ArrowRight: tabs[(i + 1) % tabs.length], ArrowLeft: tabs.at(i - 1), Home: tabs[0], End: tabs.at(-1) }[e.key];
    if (next) { e.preventDefault(); selectTab(next, true); }
  });
})();
