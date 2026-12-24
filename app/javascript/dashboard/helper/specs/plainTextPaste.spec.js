import { mount } from '@vue/test-utils';
import { createStore } from 'vuex';
import Editor from 'dashboard/components/widgets/WootWriter/Editor.vue';
import EditableEmailBody from 'dashboard/components-next/message/forward/EditableEmailBody.vue';

vi.mock('vue-router', () => ({
  useRoute: () => ({ params: { accountId: 1 } }),
  useRouter: () => ({ push: vi.fn() }),
}));

const zeroRect = { top: 0, bottom: 0, left: 0, right: 0, width: 0, height: 0 };
Range.prototype.getClientRects = () => [zeroRect];
Range.prototype.getBoundingClientRect = () => zeroRect;
Element.prototype.scrollIntoView = () => {};

const LINK_HTML =
  '<a href="https://admin.internal.test/players/42">Player 42</a>';

const paste = (element, html, text) => {
  const event = new Event('paste', { bubbles: true, cancelable: true });
  event.clipboardData = {
    files: [],
    getData: type => ({ 'text/html': html, 'text/plain': text })[type],
  };
  element.dispatchEvent(event);
  return event;
};

describe('plain text paste', () => {
  let wrapper = null;

  afterEach(() => wrapper.unmount());

  describe('in the message editor', () => {
    const store = createStore({
      getters: {
        getUISettings: () => ({ editor_message_key: 'enter' }),
        getSelectedChat: () => ({}),
        'globalConfig/get': () => ({}),
        'globalConfig/isOnChatwootCloud': () => false,
        'accounts/getAccount': () => () => ({}),
        'accounts/getUIFlags': () => ({}),
        'accounts/isFeatureEnabledonAccount': () => () => false,
        'draftMessages/getReplyEditorMode': () => 'reply',
      },
    });

    const pasteInEditor = (html, text, props = {}) => {
      wrapper = mount(Editor, {
        props: { modelValue: '', channelType: 'Channel::WebWidget', ...props },
        global: { plugins: [store] },
        attachTo: document.body,
      });
      return paste(wrapper.find('.ProseMirror').element, html, text);
    };

    const lastContent = () => wrapper.emitted('update:modelValue').at(-1)[0];

    it('drops embedded links and formatting', () => {
      const event = pasteInEditor(
        `${LINK_HTML} is <strong>verified</strong>`,
        'Player 42 is verified'
      );

      expect(event.defaultPrevented).toBe(true);
      expect(lastContent()).toBe('Player 42 is verified');
    });

    it('drops them in a private note too', () => {
      pasteInEditor(LINK_HTML, 'Player 42', { isPrivate: true });

      expect(lastContent()).toBe('Player 42');
    });

    it('keeps the lines of the copied text', () => {
      pasteInEditor('<p>First</p><p>Second</p>', 'First\nSecond');

      const lines = wrapper.findAll('.ProseMirror p').map(line => line.text());
      expect(lines).toEqual(['First', 'Second']);
    });

    it('does not paste rich content that has no text version', () => {
      const event = pasteInEditor(LINK_HTML, '');

      expect(event.defaultPrevented).toBe(true);
      expect(wrapper.emitted('update:modelValue')).toBeUndefined();
    });
  });

  it('drops embedded links in a forwarded email', () => {
    document.execCommand = vi.fn();
    wrapper = mount(EditableEmailBody, {
      props: { html: '<p>Forwarded email</p>' },
    });

    const event = paste(
      wrapper.find('[contenteditable]').element,
      LINK_HTML,
      'Player 42'
    );

    expect(event.defaultPrevented).toBe(true);
    expect(document.execCommand).toHaveBeenCalledWith(
      'insertText',
      false,
      'Player 42'
    );
    delete document.execCommand;
  });
});
