import { flushPromises, mount } from '@vue/test-utils';
import { createPinia, setActivePinia } from 'pinia';
import ForgottenChatsAPI from 'dashboard/api/forgottenChats';
import { useForgottenChatsStore } from 'dashboard/stores/forgottenChats';
import ColorPicker from 'dashboard/components-next/colorpicker/ColorPicker.vue';
import ForgottenChats from '../ForgottenChats.vue';

vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('dashboard/api/forgottenChats', () => ({
  default: { get: vi.fn(), updateSettings: vi.fn() },
}));

const settings = {
  enabled: true,
  warning_after: 3,
  critical_after: 7,
  repeat_interval: 2,
  max_notifications: 3,
  warning_color: '#FFC53D',
  critical_color: '#E5484D',
};

describe('ForgottenChats settings', () => {
  let wrapper;

  beforeEach(() => {
    vi.clearAllMocks();
    const pinia = createPinia();
    setActivePinia(pinia);
    useForgottenChatsStore().$patch({ settings });
    ForgottenChatsAPI.updateSettings.mockResolvedValue({});
    ForgottenChatsAPI.get.mockResolvedValue({
      data: { settings, server_time: 1000, conversations: [] },
    });
    wrapper = mount(ForgottenChats, {
      attachTo: document.body,
      global: { plugins: [pinia] },
    });
  });

  afterEach(() => wrapper.unmount());

  it('does not save when a color picker is opened', async () => {
    await wrapper.findComponent(ColorPicker).get('button').trigger('click');
    await flushPromises();

    expect(ForgottenChatsAPI.updateSettings).not.toHaveBeenCalled();
  });

  it('saves with the save button', async () => {
    await wrapper.findAll('button').at(-1).trigger('click');
    await flushPromises();

    expect(ForgottenChatsAPI.updateSettings).toHaveBeenCalledWith(settings);
  });
});
