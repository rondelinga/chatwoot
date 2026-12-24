const plainText = event => event.clipboardData.getData('text/plain');

export const pastePlainTextInEditor = (view, event) => {
  if (event.clipboardData.files.length) return;

  event.preventDefault();
  const text = plainText(event);
  if (text) view.pasteText(text, event);
};

export const pastePlainTextInPage = event => {
  event.preventDefault();
  document.execCommand('insertText', false, plainText(event));
};
