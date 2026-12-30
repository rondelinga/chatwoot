import { flushPromises, mount } from '@vue/test-utils';
import { createStore } from 'vuex';
import EmailAddressSettings from '../EmailAddressSettings.vue';

const { alert } = vi.hoisted(() => ({
  alert: vi.fn(),
}));

vi.mock('dashboard/composables', () => ({ useAlert: alert }));

const SAVE_LABEL = 'INBOX_MGMT.SETTINGS_POPUP.EMAIL_ADDRESS.SAVE';
const ERROR_TEXT = 'INBOX_MGMT.SETTINGS_POPUP.EMAIL_ADDRESS.ERROR';

const emailInbox = { id: 7, email: 'carlos@example.com' };

const updateInbox = vi.fn();

const mountSettings = () => {
  const store = createStore({
    modules: {
      inboxes: {
        namespaced: true,
        actions: { updateInbox },
      },
    },
  });

  return mount(EmailAddressSettings, {
    props: { inbox: emailInbox },
    global: {
      plugins: [store],
      stubs: { NextButton: false },
    },
  });
};

const saveButton = wrapper =>
  wrapper.findAll('button').find(button => button.text() === SAVE_LABEL);

const saveAddress = async (wrapper, address) => {
  await wrapper.get('input[type="email"]').setValue(address);
  await saveButton(wrapper).trigger('click');
  await flushPromises();
};

describe('EmailAddressSettings', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    updateInbox.mockResolvedValue();
  });

  it('shows the current address', () => {
    const wrapper = mountSettings();

    expect(wrapper.get('input[type="email"]').element.value).toBe(
      'carlos@example.com'
    );
  });

  describe('when the address is unchanged', () => {
    it('disables the save button', () => {
      const wrapper = mountSettings();

      expect(saveButton(wrapper).attributes('disabled')).toBeDefined();
    });
  });

  describe('when a new valid address is saved', () => {
    it('sends the trimmed address', async () => {
      const wrapper = mountSettings();

      await saveAddress(wrapper, '  maria@example.com ');

      expect(updateInbox).toHaveBeenCalledWith(expect.anything(), {
        id: 7,
        formData: false,
        channel: { email: 'maria@example.com' },
      });
    });

    it('confirms the update', async () => {
      const wrapper = mountSettings();

      await saveAddress(wrapper, 'maria@example.com');

      expect(alert).toHaveBeenCalledWith('INBOX_MGMT.EDIT.API.SUCCESS_MESSAGE');
    });
  });

  describe('when the address is invalid', () => {
    it('shows the validation error', async () => {
      const wrapper = mountSettings();

      await saveAddress(wrapper, 'maria at example.com');

      expect(wrapper.text()).toContain(ERROR_TEXT);
    });

    it('does not send the address', async () => {
      const wrapper = mountSettings();

      await saveAddress(wrapper, 'maria at example.com');

      expect(updateInbox).not.toHaveBeenCalled();
    });
  });

  describe('when the server rejects the address', () => {
    it('shows the server message', async () => {
      updateInbox.mockRejectedValue(new Error('Email has already been taken'));
      const wrapper = mountSettings();

      await saveAddress(wrapper, 'taken@example.com');

      expect(alert).toHaveBeenCalledWith('Email has already been taken');
    });
  });

  describe('when the inbox address changes', () => {
    it('shows the new address', async () => {
      const wrapper = mountSettings();

      await wrapper.setProps({
        inbox: { ...emailInbox, id: 9, email: 'support@example.com' },
      });

      expect(wrapper.get('input[type="email"]').element.value).toBe(
        'support@example.com'
      );
    });
  });
});
