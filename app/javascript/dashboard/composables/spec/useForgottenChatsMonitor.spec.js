import { defineComponent, h, ref } from 'vue';
import { flushPromises, mount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import { emitter } from 'shared/helpers/mitt';
import { BUS_EVENTS } from 'shared/constants/busEvents';
import ForgottenChatsAPI from 'dashboard/api/forgottenChats';
import { FORGOTTEN_CHATS_EVENTS } from 'dashboard/helper/forgottenChatsEvents';
import { useForgottenChatsMonitor } from '../useForgottenChatsMonitor';

const mocks = vi.hoisted(() => ({
  playAlertSound: vi.fn(() => Promise.resolve()),
  isWindowVisible: vi.fn(() => true),
  isMuted: vi.fn(() => false),
  soundEnabled: true,
}));

vi.mock('dashboard/api/forgottenChats', () => ({ default: { get: vi.fn() } }));
vi.mock('vue-router', () => ({ useRouter: () => ({ push: vi.fn() }) }));
vi.mock('dashboard/composables/store', () => ({
  useMapGetter: name =>
    ref(
      {
        getCurrentAccountId: 1,
        getCurrentUserID: 7,
        getSelectedChat: { id: 99 },
      }[name]
    ),
}));
vi.mock('dashboard/composables/useForgottenChatSound', () => ({
  useForgottenChatSound: () => ({
    isEnabled: { value: mocks.soundEnabled },
    sound: { value: 'chime' },
  }),
}));
vi.mock('dashboard/composables/useMutedConversations', () => ({
  isConversationMuted: mocks.isMuted,
}));
vi.mock('dashboard/helper/AudioAlerts/AudioNotificationService', () => ({
  playAlertSound: mocks.playAlertSound,
}));
vi.mock('dashboard/helper/AudioAlerts/WindowVisibilityHelper', () => ({
  default: { isWindowVisible: mocks.isWindowVisible },
}));

describe('useForgottenChatsMonitor', () => {
  let wrapper;
  const notification = vi.fn();

  const mountMonitor = async () => {
    const pinia = createPinia();
    setActivePinia(pinia);
    const Monitor = defineComponent({
      setup() {
        useForgottenChatsMonitor();
        return () => h('div');
      },
    });
    wrapper = mount(Monitor, { global: { plugins: [pinia] } });
    await flushPromises();
  };

  const forget = (overrides = {}) =>
    emitter.emit(FORGOTTEN_CHATS_EVENTS.ALERT, {
      id: 5,
      reason: 'awaiting_reply',
      first_alert: true,
      ...overrides,
    });

  beforeEach(() => {
    vi.useFakeTimers();
    vi.clearAllMocks();
    mocks.soundEnabled = true;
    mocks.isWindowVisible.mockReturnValue(true);
    mocks.isMuted.mockReturnValue(false);
    notification.permission = 'granted';
    vi.stubGlobal('Notification', notification);
    document.title = 'Chatwoot';
    ForgottenChatsAPI.get.mockResolvedValue({
      data: {
        settings: { enabled: true, warning_after: 3, critical_after: 7 },
        server_time: 1000,
        conversations: [{ id: 5, since: 700, reason: 'awaiting_reply' }],
      },
    });
  });

  afterEach(() => {
    wrapper.unmount();
    vi.useRealTimers();
    vi.unstubAllGlobals();
  });

  it('shows the number of forgotten chats in the tab title', async () => {
    await mountMonitor();
    expect(document.title).toBe('(1) Chatwoot');

    wrapper.unmount();
    expect(document.title).toBe('Chatwoot');
  });

  it('plays the sound only for the first alert', async () => {
    await mountMonitor();
    forget({ first_alert: false });
    expect(mocks.playAlertSound).not.toHaveBeenCalled();

    forget();
    expect(mocks.playAlertSound).toHaveBeenCalledWith({ tone: 'chime' });
  });

  it('respects the personal sound setting', async () => {
    mocks.soundEnabled = false;
    await mountMonitor();
    forget();

    expect(mocks.playAlertSound).not.toHaveBeenCalled();
  });

  it('notifies only when the tab is in the background', async () => {
    await mountMonitor();
    forget();
    expect(notification).not.toHaveBeenCalled();

    mocks.isWindowVisible.mockReturnValue(false);
    forget({ first_alert: false });
    expect(notification).toHaveBeenCalledTimes(1);
  });

  it('does not notify about the chat that is on the screen', async () => {
    mocks.isWindowVisible.mockReturnValue(false);
    await mountMonitor();
    forget({ id: 99 });

    expect(notification).not.toHaveBeenCalled();
    expect(mocks.playAlertSound).toHaveBeenCalled();
  });

  it('retries until the first answer arrives', async () => {
    ForgottenChatsAPI.get.mockRejectedValueOnce(new Error('502'));
    await mountMonitor();
    expect(document.title).toBe('Chatwoot');

    await vi.advanceTimersByTimeAsync(60000);
    expect(ForgottenChatsAPI.get).toHaveBeenCalledTimes(2);
    expect(document.title).toBe('(1) Chatwoot');
  });

  it('does not refresh for one more message from a waiting customer', async () => {
    await mountMonitor();
    emitter.emit(BUS_EVENTS.SUPERVISION_EVENT, {
      event: 'message.created',
      data: {
        conversation_id: 5,
        message_type: 0,
        conversation: { assignee_id: 7 },
      },
    });
    await vi.advanceTimersByTimeAsync(1000);

    expect(ForgottenChatsAPI.get).toHaveBeenCalledTimes(1);
  });

  it('refreshes within a second after a message in own chat', async () => {
    await mountMonitor();
    const message = assigneeId => ({
      event: 'message.created',
      data: { conversation_id: 42, conversation: { assignee_id: assigneeId } },
    });
    emitter.emit(BUS_EVENTS.SUPERVISION_EVENT, message(8));
    await vi.advanceTimersByTimeAsync(1000);
    expect(ForgottenChatsAPI.get).toHaveBeenCalledTimes(1);

    emitter.emit(BUS_EVENTS.SUPERVISION_EVENT, message(7));
    await vi.advanceTimersByTimeAsync(1000);
    expect(ForgottenChatsAPI.get).toHaveBeenCalledTimes(2);
  });
});
