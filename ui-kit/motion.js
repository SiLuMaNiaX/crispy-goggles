/* Motion presets on anime.js v5. Load vendor/anime.umd.min.js first, then this at the end of <body>.
   Markup: data-motion="fade-up | stagger | count | bars". Each plays once, when scrolled into view.
   Script: UIMotion.play(el, "fade-up"), UIMotion.shake(el), UIMotion.scan(container).
   With reduced motion on, or anime.js missing, content just shows in its final state. */
window.UIMotion = (() => {
  const A = window.anime;
  const reduced = matchMedia("(prefers-reduced-motion: reduce)");
  const enabled = () => Boolean(A) && !reduced.matches;
  const EASE = "outCubic";
  const hide = (els) => A.utils.set(els, { opacity: 0 });

  const presets = {
    "fade-up": {
      prepare: (el) => hide(el),
      play: (el) => A.animate(el, { opacity: [0, 1], y: [12, 0], duration: 450, ease: EASE }),
    },
    // Animates direct children. Total delay is capped so long lists stay quick.
    stagger: {
      prepare: (el) => hide([...el.children]),
      play: (el) => {
        const kids = [...el.children];
        if (!kids.length) return;
        return A.animate(kids, { opacity: [0, 1], y: [8, 0], duration: 350, ease: EASE, delay: A.stagger(Math.min(60, 400 / kids.length)) });
      },
    },
    // Counts up to the first number in the text, keeping prefix, suffix, commas and decimals.
    count: {
      play: (el) => {
        const text = el.textContent;
        const m = text.match(/\d[\d,]*(?:\.\d+)?/);
        if (!m) return;
        const digits = (m[0].split(".")[1] || "").length;
        const fmt = new Intl.NumberFormat("en-US", { minimumFractionDigits: digits, maximumFractionDigits: digits, useGrouping: m[0].includes(",") });
        const state = { v: 0 };
        return A.animate(state, {
          v: Number(m[0].replaceAll(",", "")), duration: 900, ease: "outExpo",
          onUpdate: () => { el.textContent = text.replace(m[0], fmt.format(state.v)); },
          onComplete: () => { el.textContent = text; },
        });
      },
    },
    // Grows each .ui-bar fill from the left.
    bars: {
      play: (el) => {
        const fills = [...el.querySelectorAll(".ui-bar > span")];
        if (!fills.length) return;
        for (const f of fills) f.style.transformOrigin = "left";
        return A.animate(fills, { scaleX: [0, 1], duration: 700, ease: EASE, delay: A.stagger(60) });
      },
    },
  };

  const play = (el, name) => (enabled() && presets[name] ? presets[name].play(el) : undefined);
  const shake = (el) => (enabled() ? A.animate(el, { x: [0, -6, 6, -4, 4, 0], duration: 350, ease: "inOutSine" }) : undefined);

  const observer = new IntersectionObserver((entries) => {
    for (const { isIntersecting, target } of entries) {
      if (!isIntersecting) continue;
      observer.unobserve(target);
      const preset = presets[target.dataset.motion];
      if (enabled()) preset.play(target);
      else if (preset.prepare) A.utils.set([target, ...target.children], { opacity: 1 }); // reduced motion turned on after load
    }
  });

  // Call again on content added later.
  function scan(scope = document) {
    if (!enabled()) return;
    for (const el of scope.querySelectorAll("[data-motion]:not([data-motion-ready])")) {
      const preset = presets[el.dataset.motion];
      if (!preset) continue;
      el.dataset.motionReady = "";
      preset.prepare?.(el);
      observer.observe(el);
    }
  }

  document.addEventListener("ui:open", (e) => {
    if (enabled()) A.animate(e.target, { opacity: [0, 1], scale: [0.96, 1], duration: 180, ease: EASE });
  }, true);

  scan();
  return { play, shake, scan, presets: Object.keys(presets) };
})();
