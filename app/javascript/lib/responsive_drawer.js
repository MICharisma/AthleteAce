// Adapted from Kitze/barecn src/kitze-ui.js for Stimulus lifecycle. MIT, see vendor/licenses/barecn.txt.
export function responsiveDrawer(dialog) {

  const panel = dialog.querySelector(".bare-drawer-panel, .kitze-drawer-panel");
  const body = dialog.querySelector(".bare-drawer-body, .kitze-drawer-body");

  const open = () => {
    if (dialog.open) return;
    delete dialog.dataset.closing;
    dialog.style.setProperty("--drawer-swipe-y", "0px");
    dialog.style.setProperty("--drawer-swipe-progress", "0");
    dialog.showModal();
  };

  const close = () => {
    if (!dialog.open || dialog.dataset.closing !== undefined) return;
    dialog.dataset.closing = "";
    const finish = () => {
      if (dialog.open) dialog.close();
      delete dialog.dataset.closing;
      dialog.style.setProperty("--drawer-swipe-y", "0px");
      dialog.style.setProperty("--drawer-swipe-progress", "0");
    };
    window.matchMedia("(prefers-reduced-motion: reduce)").matches ? finish() : setTimeout(finish, 260);
  };

  dialog.addEventListener("click", (e) => {
    if (e.target === dialog || e.target.closest("[data-bare-close]")) close();
  });
  dialog.addEventListener("cancel", (e) => {
    e.preventDefault();
    close();
  });

  if (panel) {
    let drag = false, y0 = 0, dy = 0, t0 = 0, pid = null;
    const isSheet = () => window.matchMedia("(max-width: 767.98px)").matches;

    const end = (dismiss) => {
      if (!drag) return;
      drag = false;
      delete dialog.dataset.swiping;
      if (pid !== null) {
        panel.releasePointerCapture?.(pid);
        pid = null;
      }
      const v = dy / Math.max(1, performance.now() - t0);
      const mh = Math.max(panel.offsetHeight, 240);
      if (dismiss && (dy > mh * 0.3 || (dy > 40 && v > 0.45))) close();
      else {
        dialog.style.setProperty("--drawer-swipe-y", "0px");
        dialog.style.setProperty("--drawer-swipe-progress", "0");
      }
    };

    panel.addEventListener("pointerdown", (e) => {
      if (!isSheet() || e.button > 0) return;
      const onHandle = Boolean(e.target.closest(".bare-drawer-handle-bar, .bare-drawer-header, .kitze-drawer-handle-bar, .kitze-drawer-header"));
      if (!onHandle && body && body.scrollTop > 0) return;
      if (e.target.closest("a, button, input, textarea, select, [role='button']")) return;
      drag = true;
      y0 = e.clientY;
      dy = 0;
      t0 = performance.now();
      pid = e.pointerId;
      dialog.dataset.swiping = "";
      panel.setPointerCapture?.(pid);
    });
    panel.addEventListener("pointermove", (e) => {
      if (!drag || e.pointerId !== pid) return;
      const d = e.clientY - y0;
      if (d < 0 && body && body.scrollTop > 0) return end(false);
      dy = d < 0 ? d * 0.18 : d;
      const p = Math.max(0, Math.min(1, dy / Math.max(panel.offsetHeight, 240)));
      dialog.style.setProperty("--drawer-swipe-y", `${dy}px`);
      dialog.style.setProperty("--drawer-swipe-progress", p.toFixed(3));
    });
    panel.addEventListener("pointerup", () => end(true));
    panel.addEventListener("pointercancel", () => end(false));
  }
  return { open }
}
