let announcer: HTMLElement | undefined;

function copyAnnouncer() {
  if (!announcer?.isConnected) {
    announcer = document.createElement("div");
    announcer.className = "copy-announcer";
    announcer.setAttribute("role", "status");
    document.body.append(announcer);
  }
  return announcer;
}

export function bindCopyFeedback(control: HTMLElement, idle: HTMLElement, copy: () => Promise<void>, feedback = control) {
  feedback.classList.add("copy-control");
  feedback.dataset.copyState = "idle";
  idle.dataset.copyLabel = "idle";
  if (control instanceof HTMLButtonElement) idle.setAttribute("aria-hidden", "true");

  for (const [state, text] of [["copied", "Copied!"], ["error", "Failed"]]) {
    const label = document.createElement("span");
    label.className = "copy-feedback";
    label.dataset.copyLabel = state;
    label.setAttribute("aria-hidden", "true");
    label.textContent = text;
    feedback.append(label);
  }
  const status = copyAnnouncer();
  const name = control.getAttribute("aria-label") ?? "复制";
  let timer = 0;
  let request = 0;
  control.addEventListener("click", async () => {
    const version = ++request;
    status.textContent = "";
    let state = "copied";
    try {
      await copy();
    } catch {
      state = "error";
    }
    if (version !== request) return;
    feedback.dataset.copyState = state;
    status.textContent = `${name}：${state === "copied" ? "已复制" : "无法复制"}`;
    window.clearTimeout(timer);
    timer = window.setTimeout(() => { feedback.dataset.copyState = "idle"; }, 1400);
  });
}
