import { emitter } from 'shared/helpers/mitt';
import { BUS_EVENTS } from 'shared/constants/busEvents';

export const MESSAGE_EDIT_WINDOW_SECONDS = 5 * 60;
export const MESSAGE_EDIT_LIMIT = 2;
export const EDIT_MESSAGE_EVENT = 'FORK_EDIT_MESSAGE';

const editsUsed = contentAttributes => {
  const stored = Number(
    contentAttributes?.editCount ?? contentAttributes?.edit_count
  );
  if (Number.isFinite(stored) && stored > 0) return stored;

  return contentAttributes?.edited ? 1 : 0;
};

export const canEditOutgoingMessage = ({
  private: isPrivate,
  content,
  messageType,
  contentType,
  contentAttributes,
  createdAt,
  outgoingType,
  textContentType,
  conversationStatus,
}) => {
  if (isPrivate || !content) return false;
  if (messageType !== outgoingType) return false;
  if (contentType !== textContentType) return false;
  if (contentAttributes?.deleted) return false;
  if (conversationStatus === 'resolved') return false;
  if (editsUsed(contentAttributes) >= MESSAGE_EDIT_LIMIT) return false;

  return Date.now() / 1000 - createdAt < MESSAGE_EDIT_WINDOW_SECONDS;
};

export const openMessageEdit = message => {
  // Expands a folded reply box via the existing upstream listener.
  emitter.emit(BUS_EVENTS.TOGGLE_REPLY_TO_MESSAGE);
  emitter.emit(EDIT_MESSAGE_EVENT, message);
};
