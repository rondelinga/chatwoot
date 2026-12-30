import { emitter } from 'shared/helpers/mitt';

export const FORGOTTEN_CHATS_EVENTS = {
  ALERT: 'conversation.forgotten',
  SETTINGS_UPDATED: 'forgotten_chats.settings_updated',
};

// Passes the websocket events on to the forgotten chats monitor
export const forgottenChatsCableHandlers = Object.fromEntries(
  Object.values(FORGOTTEN_CHATS_EVENTS).map(event => [
    event,
    data => emitter.emit(event, data),
  ])
);
