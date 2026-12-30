import { mount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { useForgottenChatsStore } from 'dashboard/stores/forgottenChats';
import ForgottenChatMark from '../ForgottenChatMark.vue';

const TIME = '[data-test-id="forgotten-chat-time"]';
const FRAME = '[data-test-id="forgotten-chat-frame"]';

describe('ForgottenChatMark', () => {
  const mountMark = (waitingSeconds, props = {}) => {
    const pinia = createPinia();
    setActivePinia(pinia);
    const store = useForgottenChatsStore();
    store.$patch({
      now: 10_000,
      chats: { 5: { id: 5, since: 10_000 - waitingSeconds } },
      settings: {
        enabled: true,
        warning_after: 3,
        critical_after: 7,
        warning_color: '#ffc53d',
        critical_color: '#e5484d',
      },
    });
    return mount(ForgottenChatMark, {
      props: { conversationId: 5, ...props },
      global: { plugins: [pinia] },
    });
  };

  it('shows nothing before the first threshold', () => {
    expect(mountMark(179).find(TIME).exists()).toBe(false);
  });

  it('shows the waiting time', () => {
    expect(mountMark(372).get(TIME).text()).toBe('6:12');
  });

  it('frames the card with the color of the threshold', () => {
    const frameStyle = seconds =>
      mountMark(seconds, { showFrame: true }).get(FRAME).attributes('style');

    expect(frameStyle(200)).toContain('255, 197, 61');
    expect(frameStyle(1000)).toContain('229, 72, 77');
  });

  it('has no frame in the chat header', () => {
    expect(mountMark(200).find(FRAME).exists()).toBe(false);
  });
});
