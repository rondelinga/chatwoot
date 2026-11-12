import { computed, ref, watch } from 'vue';
import {
  unrefElement,
  useEventListener,
  useResizeObserver,
} from '@vueuse/core';
import { useMapGetter } from 'dashboard/composables/store';
import { getReadMessages } from 'dashboard/helper/conversationHelper';
import { MESSAGE_TYPE } from 'shared/constants/messages';

const NEAR_BOTTOM_DISTANCE = 150;
const JUMP_OFFSET = 24;
const EDGE_TOLERANCE = 4;

const getMessageNode = ({ id }) => document.getElementById(`message${id}`);
const getNumericIds = messages =>
  messages.map(({ id }) => Number(id)).filter(Boolean);

/**
 * Tracks the incoming messages the agent has not seen yet below the visible part of the list.
 * @param {import('vue').Ref} panelRef - The scrollable message list.
 */
export function useJumpToLatest(panelRef) {
  const currentChat = useMapGetter('getSelectedChat');
  const messages = computed(() => currentChat.value.messages || []);
  const lastSeenMessageId = ref(null);
  const newMessagesCount = ref(0);
  let previousScrollTop = 0;

  const rememberSeenMessages = () => {
    lastSeenMessageId.value = Math.max(0, ...getNumericIds(messages.value));
  };

  const rememberReadMessages = () => {
    const readIds = getNumericIds(
      getReadMessages(messages.value, currentChat.value.agent_last_seen_at)
    );
    lastSeenMessageId.value = readIds.length
      ? Math.max(...readIds)
      : Math.min(...getNumericIds(messages.value)) - 1;
  };

  const getUnseenMessages = () => {
    if (lastSeenMessageId.value === null) return [];
    return messages.value.filter(
      ({ id, message_type: type }) =>
        type === MESSAGE_TYPE.INCOMING && id > lastSeenMessageId.value
    );
  };

  const splitUnseenByVisibility = panel => {
    const coveredHeight = parseFloat(getComputedStyle(panel).paddingBottom);
    const visibleBottom = panel.getBoundingClientRect().bottom - coveredHeight;
    const reached = [];
    const below = [];
    getUnseenMessages().forEach(message => {
      const node = getMessageNode(message);
      if (!node) return;
      const isBelow =
        node.getBoundingClientRect().top > visibleBottom - EDGE_TOLERANCE;
      (isBelow ? below : reached).push(message);
    });
    return { reached, below };
  };

  const updateNewMessagesCount = () => {
    const panel = unrefElement(panelRef);
    newMessagesCount.value = panel
      ? splitUnseenByVisibility(panel).below.length
      : 0;
  };

  const onScroll = () => {
    const panel = unrefElement(panelRef);
    const isScrollingDown = panel.scrollTop > previousScrollTop;
    previousScrollTop = panel.scrollTop;
    if (isScrollingDown) {
      const { reached } = splitUnseenByVisibility(panel);
      if (reached.length) {
        lastSeenMessageId.value = Math.max(...getNumericIds(reached));
      }
    }
    updateNewMessagesCount();
  };

  const getScrollTopFor = (panel, node) =>
    panel.scrollTop +
    node.getBoundingClientRect().top -
    panel.getBoundingClientRect().top;

  const jumpToLatest = () => {
    const panel = unrefElement(panelRef);
    if (!panel) return;

    const [firstMessage] = splitUnseenByVisibility(panel).below;
    const top = firstMessage
      ? getScrollTopFor(panel, getMessageNode(firstMessage)) - JUMP_OFFSET
      : panel.scrollHeight;
    panel.scrollTo({ top, behavior: 'smooth' });
  };

  const landsNearBottom = node => {
    const panel = unrefElement(panelRef);
    const maxScrollTop = panel.scrollHeight - panel.clientHeight;
    return maxScrollTop - getScrollTopFor(panel, node) <= NEAR_BOTTOM_DISTANCE;
  };

  const landOnMessage = node => {
    const isNearBottom = landsNearBottom(node);
    if (isNearBottom) {
      rememberSeenMessages();
    } else if (lastSeenMessageId.value === null) {
      rememberReadMessages();
    }
    return isNearBottom;
  };

  watch(
    () => currentChat.value.id,
    () => {
      lastSeenMessageId.value = null;
      newMessagesCount.value = 0;
    }
  );
  watch(() => messages.value.length, updateNewMessagesCount, { flush: 'post' });
  useEventListener(panelRef, 'scroll', onScroll);
  useResizeObserver(panelRef, updateNewMessagesCount);

  return {
    newMessagesCount,
    rememberSeenMessages,
    jumpToLatest,
    landOnMessage,
  };
}
