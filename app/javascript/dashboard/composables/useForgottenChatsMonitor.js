import { computed, onBeforeUnmount, onMounted, watch } from 'vue';
import { useRouter } from 'vue-router';
import { useI18n } from 'vue-i18n';
import { useDebounceFn, useIntervalFn, useThrottleFn } from '@vueuse/core';
import { useEmitter } from 'dashboard/composables/emitter';
import { useMapGetter } from 'dashboard/composables/store';
import { useForgottenChatSound } from 'dashboard/composables/useForgottenChatSound';
import { isConversationMuted } from 'dashboard/composables/useMutedConversations';
import { playAlertSound } from 'dashboard/helper/AudioAlerts/AudioNotificationService';
import WindowVisibilityHelper from 'dashboard/helper/AudioAlerts/WindowVisibilityHelper';
import { FORGOTTEN_CHATS_EVENTS } from 'dashboard/helper/forgottenChatsEvents';
import { conversationUrl, frontendURL } from 'dashboard/helper/URLHelper';
import { useForgottenChatsStore } from 'dashboard/stores/forgottenChats';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import { MESSAGE_TYPE } from 'shared/constants/messages';

const TICK_MS = 1000;
// Working hours start and end without an event, so the list is also refreshed on a timer
const REFRESH_MS = 60000;
const REFRESH_DEBOUNCE_MS = 300;
// Chats that become forgotten together make one sound
const SOUND_THROTTLE_MS = 3000;

const REFRESH_EVENTS = [
  'message.created',
  'assignee.changed',
  'conversation.status_changed',
];

/**
 * Keeps the agent's forgotten chats up to date and alerts about them.
 */
export function useForgottenChatsMonitor() {
  const router = useRouter();
  const { t } = useI18n();
  const forgottenChats = useForgottenChatsStore();
  const { isEnabled: isSoundEnabled, sound } = useForgottenChatSound();
  const accountId = useMapGetter('getCurrentAccountId');
  const currentUserId = useMapGetter('getCurrentUserID');
  const selectedChat = useMapGetter('getSelectedChat');
  const pageTitle = document.title;

  const refresh = async () => {
    try {
      await forgottenChats.fetch();
    } catch {
      // The next refresh retries, until then the last known chats stay marked
    }
  };
  const refreshSoon = useDebounceFn(refresh, REFRESH_DEBOUNCE_MS, {
    maxWait: TICK_MS,
  });

  const onConversationEvent = ({ event, data }) => {
    if (!forgottenChats.settings.enabled) return;
    if (!REFRESH_EVENTS.includes(event)) return;

    const isMessage = event === 'message.created';
    const conversationId = isMessage ? data.conversation_id : data.id;
    const chat = forgottenChats.chats[conversationId];
    // One more message from a waiting customer changes nothing
    const isRepeated =
      isMessage &&
      data.message_type === MESSAGE_TYPE.INCOMING &&
      chat?.reason === 'awaiting_reply';
    if (isRepeated) return;

    const assigneeId = isMessage
      ? data.conversation?.assignee_id
      : data.meta?.assignee?.id;
    const isMine = assigneeId === currentUserId.value;
    if (isMine || chat) refreshSoon();
  };

  const playSound = useThrottleFn(() => {
    // The browser blocks sounds until the agent interacts with the page
    playAlertSound({ tone: sound.value }).catch(() => {});
  }, SOUND_THROTTLE_MS);

  const showBrowserNotification = ({ id, reason, contact_name: name }) => {
    if (window.Notification?.permission !== 'granted') return;

    const body =
      reason === 'customer_silent'
        ? t('FORGOTTEN_CHATS.REASON.CUSTOMER_SILENT')
        : t('FORGOTTEN_CHATS.REASON.AWAITING_REPLY');
    const notification = new Notification(
      t('FORGOTTEN_CHATS.NOTIFICATION_TITLE', { name: name || `#${id}` }),
      { body, tag: `forgotten-chat-${id}`, renotify: true }
    );
    notification.onclick = () => {
      window.focus();
      router.push(
        frontendURL(conversationUrl({ accountId: accountId.value, id }))
      );
      notification.close();
    };
  };

  const isOnScreen = id =>
    !document.hidden && selectedChat.value?.id === Number(id);

  const onForgotten = data => {
    if (isConversationMuted(data.id)) return;

    if (data.first_alert && isSoundEnabled.value) playSound();
    if (!WindowVisibilityHelper.isWindowVisible() && !isOnScreen(data.id)) {
      showBrowserNotification(data);
    }
  };

  useEmitter(BUS_EVENTS.SUPERVISION_EVENT, onConversationEvent);
  useEmitter(FORGOTTEN_CHATS_EVENTS.ALERT, onForgotten);
  useEmitter(FORGOTTEN_CHATS_EVENTS.SETTINGS_UPDATED, refresh);
  useEmitter(BUS_EVENTS.WEBSOCKET_RECONNECT, refresh);

  useIntervalFn(() => forgottenChats.tick(), TICK_MS);
  useIntervalFn(() => {
    // Until the first answer it is unknown whether the feature is enabled
    if (forgottenChats.settings.enabled || !forgottenChats.isLoaded) refresh();
  }, REFRESH_MS);

  const titleWithCount = computed(() =>
    forgottenChats.forgottenCount
      ? `(${forgottenChats.forgottenCount}) ${pageTitle}`
      : pageTitle
  );
  watch(titleWithCount, title => {
    document.title = title;
  });

  onMounted(refresh);
  onBeforeUnmount(() => {
    document.title = pageTitle;
    forgottenChats.clear();
  });
}
