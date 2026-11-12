import { effectScope, nextTick, ref } from 'vue';
import { useMapGetter } from 'dashboard/composables/store';
import { useJumpToLatest } from '../useJumpToLatest';

vi.mock('dashboard/composables/store');

const PANEL_HEIGHT = 500;
const INCOMING = 0;
const OUTGOING = 1;

describe('useJumpToLatest', () => {
  let scope;
  let chat;
  let panel;
  let jump;

  const renderMessage = ({ id, top }) => {
    const node = document.createElement('div');
    node.id = `message${id}`;
    node.getBoundingClientRect = () => ({ top: top - panel.scrollTop });
    panel.appendChild(node);
  };

  const addMessage = async ({ id, top, type = INCOMING, createdAt = id }) => {
    renderMessage({ id, top });
    chat.value.messages.push({
      id,
      message_type: type,
      created_at: createdAt,
    });
    await nextTick();
  };

  const scrollTo = top => {
    panel.scrollTop = top;
    panel.dispatchEvent(new Event('scroll'));
  };

  beforeEach(() => {
    panel = document.createElement('div');
    panel.style.paddingBottom = '0px';
    document.body.appendChild(panel);
    Object.defineProperties(panel, {
      scrollTop: { value: 0, writable: true },
      scrollHeight: { value: 2000, writable: true },
      clientHeight: { value: PANEL_HEIGHT },
    });
    panel.getBoundingClientRect = () => ({ top: 0, bottom: PANEL_HEIGHT });
    panel.scrollTo = vi.fn();

    chat = ref({ id: 1, agent_last_seen_at: 0, messages: [] });
    useMapGetter.mockReturnValue(chat);
    scope = effectScope();
    jump = scope.run(() => useJumpToLatest(ref(panel)));
  });

  afterEach(() => {
    scope.stop();
    panel.remove();
  });

  it('counts incoming messages that arrive below the visible part', async () => {
    await addMessage({ id: 1, top: 100 });
    jump.rememberSeenMessages();
    await addMessage({ id: 2, top: 900 });
    await addMessage({ id: 3, top: 1000, type: OUTGOING });

    expect(jump.newMessagesCount.value).toBe(1);
  });

  it('counts the first replies in a chat without incoming messages', async () => {
    await addMessage({ id: 1, top: 100, type: OUTGOING });
    jump.rememberSeenMessages();
    await addMessage({ id: 2, top: 900 });

    expect(jump.newMessagesCount.value).toBe(1);
  });

  it('does not count messages that were already read', async () => {
    await addMessage({ id: 1, top: 900 });
    jump.rememberSeenMessages();
    scrollTo(0);

    expect(jump.newMessagesCount.value).toBe(0);
  });

  it('drops messages from the count as they scroll into view', async () => {
    jump.rememberSeenMessages();
    await addMessage({ id: 1, top: 900 });
    await addMessage({ id: 2, top: 1500 });
    scrollTo(600);

    expect(jump.newMessagesCount.value).toBe(1);
  });

  it('counts messages covered by the collapsed reply bar', async () => {
    panel.style.paddingBottom = '64px';
    jump.rememberSeenMessages();
    await addMessage({ id: 1, top: 400 });
    await addMessage({ id: 2, top: 460 });

    expect(jump.newMessagesCount.value).toBe(1);
  });

  it('does not count seen messages again after scrolling back up', async () => {
    jump.rememberSeenMessages();
    await addMessage({ id: 1, top: 900 });
    await addMessage({ id: 2, top: 1000 });
    await addMessage({ id: 3, top: 1500 });
    scrollTo(600);
    expect(jump.newMessagesCount.value).toBe(1);

    scrollTo(0);
    expect(jump.newMessagesCount.value).toBe(1);
  });

  describe('when the chat opens on an old message', () => {
    beforeEach(async () => {
      chat.value.agent_last_seen_at = 10;
      await addMessage({ id: 1, top: 100, createdAt: 5 });
      await addMessage({ id: 2, top: 1000, createdAt: 15 });
      await addMessage({ id: 3, top: 1500, createdAt: 20 });
      scrollTo(1500);
      jump.landOnMessage(panel.children[0]);
      scrollTo(1400);
      scrollTo(100);
    });

    it('counts the messages unread at that moment', () => {
      expect(jump.newMessagesCount.value).toBe(2);
    });

    it('keeps the count once the chat is marked as read', async () => {
      chat.value.agent_last_seen_at = 30;
      await nextTick();
      scrollTo(50);

      expect(jump.newMessagesCount.value).toBe(2);
    });
  });

  it('starts over when the chat changes', async () => {
    await addMessage({ id: 5, top: 100 });
    jump.rememberSeenMessages();
    await addMessage({ id: 6, top: 900 });
    chat.value = { id: 2, agent_last_seen_at: 0, messages: [] };
    await nextTick();
    expect(jump.newMessagesCount.value).toBe(0);

    jump.rememberSeenMessages();
    await addMessage({ id: 3, top: 900 });
    expect(jump.newMessagesCount.value).toBe(1);
  });

  it('jumps to the first new message below', async () => {
    await addMessage({ id: 1, top: 100 });
    jump.rememberSeenMessages();
    await addMessage({ id: 2, top: 900 });
    await addMessage({ id: 3, top: 1200 });
    jump.jumpToLatest();

    expect(panel.scrollTo).toHaveBeenCalledWith({
      top: 876,
      behavior: 'smooth',
    });
  });

  it('jumps to the end when the new messages are above', async () => {
    await addMessage({ id: 1, top: 100 });
    scrollTo(600);
    jump.jumpToLatest();

    expect(panel.scrollTo).toHaveBeenCalledWith({
      top: 2000,
      behavior: 'smooth',
    });
  });

  it('tells whether scrolling to a message ends at the bottom', async () => {
    await addMessage({ id: 1, top: 100 });
    await addMessage({ id: 2, top: 1900 });
    const [first, last] = panel.children;

    expect(jump.landOnMessage(first)).toBe(false);
    expect(jump.landOnMessage(last)).toBe(true);
  });

  it('treats a list that fits the screen as being at the bottom', async () => {
    panel.scrollHeight = PANEL_HEIGHT;
    await addMessage({ id: 1, top: 100 });

    expect(jump.landOnMessage(panel.children[0])).toBe(true);
  });
});
