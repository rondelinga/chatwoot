// Scammers pose as customers and send phishing links, so links from customers are shown to agents as plain text.
// Only the rendered page changes, not the stored message.

const LINKS = 'a, area';
// Agent messages quote the customer in reply previews and in email threads
const QUOTED_LINKS = [
  '[data-reply-quote] a',
  '[data-bubble-name="email"] blockquote a',
  '[data-bubble-name="email"] blockquote area',
].join(', ');
// Everything else in a bubble is drawn by the dashboard: file downloads, the map button, help links
const CUSTOMER_CONTENT = [
  '.prose',
  '[data-bubble-name="fallback"]',
  '[data-bubble-name="ig-story"]',
  '[data-testid="whatsapp-referral"]',
].join(', ');
const LINK_ATTRIBUTES = ['href', 'xlink:href'];

const observers = new WeakMap();

const replaceWithText = link => {
  const text = document.createElement('span');
  ['class', 'style']
    .filter(name => link.hasAttribute(name))
    .forEach(name => text.setAttribute(name, link.getAttribute(name)));
  text.append(...link.childNodes);
  link.replaceWith(text);
};

const removeAddress = link => {
  LINK_ATTRIBUTES.forEach(name => link.removeAttribute(name));
  link.classList.add('!no-underline', '!cursor-text', '![color:inherit]');
};

const disableLink = link => {
  if (!LINK_ATTRIBUTES.some(name => link.hasAttribute(name))) return;
  if (!link.closest(CUSTOMER_CONTENT)) return;

  // Message text is raw HTML and can be replaced, the link cards belong to Vue and must keep their elements
  if (link.matches('.prose a')) replaceWithText(link);
  else removeAddress(link);
};

/**
 * Makes customer links inside the element unclickable, including those rendered later.
 * The value tells whether the whole content comes from the customer, otherwise only the quotes are processed.
 */
export const vPlainLinks = {
  mounted(el, { value: isFromCustomer }) {
    const disableLinks = () =>
      el
        .querySelectorAll(isFromCustomer ? LINKS : QUOTED_LINKS)
        .forEach(disableLink);

    disableLinks();
    const observer = new MutationObserver(disableLinks);
    observer.observe(el, {
      childList: true,
      subtree: true,
      attributeFilter: LINK_ATTRIBUTES,
    });
    observers.set(el, observer);
  },
  unmounted(el) {
    observers.get(el)?.disconnect();
  },
};
