export const qs = <T extends Element>(selector: string, root: ParentNode = document) => root.querySelector<T>(selector);
export const qsa = <T extends Element>(selector: string, root: ParentNode = document) => [...root.querySelectorAll<T>(selector)];

export const normalizePath = (pathname: string) => pathname.replace(/\/$/, "");

export function copyText(value: string) {
  if (!navigator.clipboard?.writeText) return Promise.reject(new Error("Clipboard API unavailable"));
  return navigator.clipboard.writeText(value);
}
