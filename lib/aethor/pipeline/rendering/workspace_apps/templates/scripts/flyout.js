// Aethor apps portal, flyouts: a detail card opens its side flyout; the backdrop, the close button and
// Escape close it, and focus goes back to the card that opened it.
(function () {
  let opener = null;

  function closeFlyout() {
    const open = document.querySelector(".flyout.open");
    if (!open) return;
    open.classList.remove("open");
    document.body.classList.remove("flyout-open");
    if (opener) opener.focus();
    opener = null;
  }

  function openFlyout(trigger, flyout) {
    // Another flyout may be open: this one replaces it.
    document.querySelectorAll(".flyout.open").forEach(function (other) { other.classList.remove("open"); });
    opener = trigger;
    flyout.classList.add("open");
    document.body.classList.add("flyout-open");
    flyout.querySelector(".flyout-close").focus();
  }

  document.addEventListener("keydown", function (event) {
    if (event.key === "Escape") closeFlyout();
  });

  document.addEventListener("click", function (event) {
    const trigger = event.target.closest("[data-flyout]");
    if (trigger) {
      const flyout = document.getElementById(trigger.dataset.flyout);
      if (flyout) openFlyout(trigger, flyout);
      return;
    }
    if (event.target.closest("[data-flyout-close]")) closeFlyout();
  });
})();
