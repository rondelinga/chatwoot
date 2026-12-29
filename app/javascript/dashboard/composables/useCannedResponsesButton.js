import { ref, watch } from 'vue';

/**
 * Opens the editor's canned response picker from the reply box button.
 *
 * A "/" right before the caret, left there after the picker was closed, is taken as the
 * trigger, so the pick replaces it as if the picker had opened on it. Otherwise the picker
 * opens without a trigger, and Backspace in an empty search closes it instead of deleting
 * the character before the caret.
 */
export function useCannedResponsesButton({
  getEditorView,
  matchTrigger,
  range,
  searchKey,
  showMenu,
  dismiss,
  removeTrigger,
  insertCannedResponse,
}) {
  const isOpenedWithoutTrigger = ref(false);

  const openCannedResponses = () => {
    const editorView = getEditorView();
    if (!editorView) return;

    const { $from } = editorView.state.selection;
    const trigger = matchTrigger($from);
    range.value = trigger?.range ?? { from: $from.pos, to: $from.pos };
    searchKey.value = trigger?.text ?? '';
    isOpenedWithoutTrigger.value = !trigger;
    showMenu.value = true;
  };

  const onRemoveTrigger = () => {
    if (isOpenedWithoutTrigger.value) {
      dismiss();
      return;
    }
    removeTrigger();
  };

  // Without a trigger the pick goes in through a "/" typed at the caret for it, so it lands
  // exactly as a pick through "/" does: the same text, and the caret after it even for
  // several paragraphs. A space keeps that "/" off a word right before the caret.
  const selectCannedResponse = content => {
    if (!isOpenedWithoutTrigger.value) {
      insertCannedResponse(content);
      return;
    }

    const editorView = getEditorView();
    const { from } = range.value;
    const { nodeBefore } = editorView.state.doc.resolve(from);
    const trigger =
      nodeBefore?.isText && !/\s$/.test(nodeBefore.text) ? ' /' : '/';
    editorView.dispatch(editorView.state.tr.insertText(trigger, from));
    const to = from + trigger.length;
    range.value = { from: to - 1, to };
    insertCannedResponse(content);
    showMenu.value = false;
  };

  watch(showMenu, isOpen => {
    if (!isOpen) isOpenedWithoutTrigger.value = false;
  });

  return { openCannedResponses, onRemoveTrigger, selectCannedResponse };
}
