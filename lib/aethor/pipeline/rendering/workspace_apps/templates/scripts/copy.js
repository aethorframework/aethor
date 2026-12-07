// Aethor apps portal, copy: clicking a copyable capability value puts it on the clipboard, and the field
// says so for a moment.
(function () {
  const SHOWN_FOR = 1400;       // milliseconds the field shows that the value was copied

  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    return new Promise(function (resolve, reject) {
      const area = document.createElement("textarea");
      area.value = text;
      area.setAttribute("readonly", "");
      area.style.position = "fixed";
      area.style.opacity = "0";
      document.body.appendChild(area);
      area.select();
      const done = document.execCommand("copy");
      document.body.removeChild(area);
      done ? resolve() : reject(new Error("copy failed"));
    });
  }

  function show(field, copied) {
    field.classList.toggle("copied", copied);
    field.querySelector("code").textContent = copied ? field.dataset.copied : field.dataset.copy;
  }

  document.addEventListener("click", function (event) {
    const field = event.target.closest("[data-copy]");
    if (!field) return;
    copyText(field.dataset.copy).then(function () {
      show(field, true);
      clearTimeout(field.copyTimer);
      field.copyTimer = setTimeout(function () { show(field, false); }, SHOWN_FOR);
    });
  });
})();
