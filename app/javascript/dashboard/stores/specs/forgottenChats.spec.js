import { createPinia, setActivePinia } from 'pinia';
import ForgottenChatsAPI from 'dashboard/api/forgottenChats';
import { useForgottenChatsStore } from '../forgottenChats';

vi.mock('dashboard/api/forgottenChats', () => ({ default: { get: vi.fn() } }));

const settings = { enabled: true, warning_after: 3, critical_after: 7 };
const SERVER_TIME = 1_800_000_000;

describe('forgottenChats store', () => {
  let store;

  const applyChat = (overrides = {}) =>
    store.apply({
      settings: { ...settings, ...overrides },
      server_time: SERVER_TIME,
      conversations: [{ id: 5, since: SERVER_TIME, reason: 'awaiting_reply' }],
    });

  const passSeconds = seconds => {
    vi.advanceTimersByTime(seconds * 1000);
    store.tick();
  };

  beforeEach(() => {
    vi.useFakeTimers();
    // The browser clock is far from the server one
    vi.setSystemTime(new Date('2020-01-01T00:00:00Z'));
    setActivePinia(createPinia());
    store = useForgottenChatsStore();
  });

  afterEach(() => vi.useRealTimers());

  it('changes the level exactly at the thresholds', () => {
    applyChat();
    passSeconds(179);
    expect(store.getLevel(5)).toBeNull();
    passSeconds(1);
    expect(store.getLevel(5)).toBe('warning');
    passSeconds(239);
    expect(store.getLevel(5)).toBe('warning');
    passSeconds(1);
    expect(store.getLevel(5)).toBe('critical');
  });

  it('counts the forgotten chats', () => {
    applyChat();
    expect(store.forgottenCount).toBe(0);
    passSeconds(180);
    expect(store.forgottenCount).toBe(1);
  });

  it('highlights a chat with a silent customer without counting it', () => {
    applyChat();
    store.chats[5].reason = 'customer_silent';
    passSeconds(180);

    expect(store.getLevel(5)).toBe('warning');
    expect(store.forgottenCount).toBe(0);
  });

  it('marks nothing when disabled', () => {
    applyChat({ enabled: false });
    passSeconds(600);
    expect(store.getLevel(5)).toBeNull();
  });

  it('applies new thresholds to the chats already waiting', () => {
    applyChat();
    passSeconds(120);
    store.settings = { ...settings, warning_after: 1 };
    expect(store.getLevel(5)).toBe('warning');
  });

  describe('late responses', () => {
    const response = enabled => ({
      data: {
        settings: { ...settings, enabled },
        server_time: SERVER_TIME,
        conversations: [],
      },
    });
    let answerFirst;

    beforeEach(() => {
      ForgottenChatsAPI.get.mockReturnValueOnce(
        new Promise(resolve => {
          answerFirst = resolve;
        })
      );
    });

    it('do not replace newer data', async () => {
      ForgottenChatsAPI.get.mockResolvedValueOnce(response(true));
      const first = store.fetch();
      await store.fetch();
      answerFirst(response(false));
      await first;

      expect(store.settings.enabled).toBe(true);
    });

    it('are ignored after switching the account', async () => {
      const first = store.fetch();
      store.clear();
      answerFirst(response(true));
      await first;

      expect(store.isLoaded).toBe(false);
    });
  });
});
