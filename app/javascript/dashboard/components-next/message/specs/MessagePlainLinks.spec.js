import { flushPromises, mount } from '@vue/test-utils';
import { createStore } from 'vuex';
import VueDOMPurifyHTML from 'vue-dompurify-html';
import Message from '../Message.vue';
import { MESSAGE_TYPES } from '../constants';

vi.mock('vue-router', () => ({
  useRoute: () => ({ query: {} }),
  useRouter: () => ({}),
}));
vi.mock('dashboard/composables/useTranslations', async () => {
  const { ref } = await import('vue');
  return {
    useTranslations: () => ({
      hasTranslations: ref(false),
      translationContent: ref(''),
    }),
  };
});

const TEXT = 'See https://example.com and example.org';

const store = createStore({
  getters: {
    'inboxes/getInbox': () => () => ({}),
    'globalConfig/isOnChatwootCloud': () => false,
    'globalConfig/get': () => ({}),
    getConversationById: () => () => ({}),
    getAutoTranslate: () => ({}),
    getMessageTranslationState: () => () => ({}),
  },
});

const mountMessage = async props => {
  const wrapper = mount(Message, {
    props: {
      id: 1,
      conversationId: 1,
      createdAt: 1,
      currentUserId: 1,
      status: 'sent',
      messageType: MESSAGE_TYPES.INCOMING,
      ...props,
    },
    global: {
      plugins: [store, VueDOMPurifyHTML],
      stubs: {
        ContextMenu: true,
        MessageMeta: true,
        TranslationToggle: true,
        AttachmentChips: true,
        Avatar: true,
      },
    },
  });
  await flushPromises();
  return wrapper;
};

describe('links in messages', () => {
  it('are plain text in a customer message', async () => {
    const wrapper = await mountMessage({ content: TEXT });

    expect(wrapper.text()).toContain(TEXT);
    expect(wrapper.find('[href]').exists()).toBe(false);
  });

  it('are plain text in a customer email', async () => {
    const wrapper = await mountMessage({
      isEmailInbox: true,
      content: 'Confirm',
      contentAttributes: {
        email: {
          htmlContent: { full: '<a href="https://evil.com">Confirm</a>' },
          textContent: { full: 'Confirm' },
        },
      },
    });

    expect(wrapper.text()).toContain('Confirm');
    expect(wrapper.find('[href]').exists()).toBe(false);
  });

  it('are plain text in a shared link and an ad preview', async () => {
    const wrapper = await mountMessage({
      content: '',
      attachments: [
        {
          fileType: 'fallback',
          dataUrl: 'https://evil.com',
          fallbackTitle: 'Bonus',
        },
      ],
      contentAttributes: {
        referral: { sourceUrl: 'https://evil.com', headline: 'Ad' },
      },
    });

    expect(wrapper.text()).toContain('Bonus');
    expect(wrapper.text()).toContain('Ad');
    expect(wrapper.find('[href]').exists()).toBe(false);
  });

  it('are plain text in a forwarded email', async () => {
    const wrapper = await mountMessage({
      isEmailInbox: true,
      messageType: MESSAGE_TYPES.OUTGOING,
      content: 'Forwarded',
      contentAttributes: {
        forwardedMessageId: 5,
        email: {
          htmlContent: { full: '<a href="https://evil.com">Confirm</a>' },
        },
      },
    });

    expect(wrapper.text()).toContain('Confirm');
    expect(wrapper.find('[href]').exists()).toBe(false);
  });

  it('stay clickable in an agent message', async () => {
    const wrapper = await mountMessage({
      content: TEXT,
      messageType: MESSAGE_TYPES.OUTGOING,
    });

    expect(wrapper.findAll('[href]')).toHaveLength(2);
  });
});
