import { Selection } from '@chatwoot/prosemirror-schema';
import { mount } from '@vue/test-utils';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { nextTick } from 'vue';
import { createStore } from 'vuex';
import Editor from './Editor.vue';
import CannedResponse from '../conversation/CannedResponse.vue';

vi.mock('vue-router', () => ({
  useRoute: () => ({ params: { accountId: 1 } }),
  useRouter: () => ({ push: vi.fn() }),
}));

let view = null;

vi.mock('@chatwoot/prosemirror-schema', async importOriginal => {
  const actual = await importOriginal();
  class TrackedEditorView extends actual.EditorView {
    constructor(...args) {
      super(...args);
      view = this;
    }
  }
  return { ...actual, EditorView: TrackedEditorView };
});

const zeroRect = { top: 0, bottom: 0, left: 0, right: 0, width: 0, height: 0 };
Range.prototype.getClientRects = () => [zeroRect];
Range.prototype.getBoundingClientRect = () => zeroRect;
Element.prototype.scrollIntoView = () => {};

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

let wrapper = null;

afterEach(() => {
  wrapper?.unmount();
  wrapper = null;
});

const picker = () => wrapper.findComponent(CannedResponse);
const lastContent = () => wrapper.emitted('update:modelValue').at(-1)[0];

const typeAtEnd = async ({ modelValue = 'refund', typed = '', props = {} }) => {
  wrapper = mount(Editor, {
    props: { modelValue, ...props },
    global: { plugins: [store], stubs: { CannedResponse: true } },
    attachTo: document.body,
  });
  view.dispatch(view.state.tr.setSelection(Selection.atEnd(view.state.doc)));
  if (typed) view.dispatch(view.state.tr.insertText(typed));
  await nextTick();
};

const openAtEnd = async (options = {}) => {
  await typeAtEnd(options);
  if (picker().exists()) picker().vm.$emit('close');
  await nextTick();
  wrapper.vm.openCannedResponses();
  await nextTick();
};

const pick = async content => {
  picker().vm.$emit('replace', content);
  await nextTick();
};

const typeMore = async text => {
  view.dispatch(view.state.tr.insertText(text));
  await nextTick();
};

const pickThroughSlash = async content => {
  await typeAtEnd({ typed: ' /' });
  await pick(content);
  const text = lastContent();
  wrapper.unmount();
  return text;
};

describe('Editor', () => {
  describe('#openCannedResponses', () => {
    it('opens the picker with an empty search', async () => {
      await openAtEnd();

      expect(picker().props('searchKey')).toBe('');
    });

    describe('when a response is picked after a word', () => {
      it('sets the response apart with spaces', async () => {
        await openAtEnd();

        await pick('Hello');

        expect(lastContent()).toBe('refund Hello ');
      });

      it('closes the picker', async () => {
        await openAtEnd();

        await pick('Hello');

        expect(picker().exists()).toBe(false);
      });
    });

    describe('when a response is picked after a space', () => {
      it('adds no second space before it', async () => {
        await openAtEnd({ typed: ' ' });

        await pick('Hello');

        expect(lastContent()).toBe('refund Hello ');
      });
    });

    describe('when a response of several paragraphs is picked', () => {
      it('leaves the caret after it', async () => {
        await openAtEnd({ modelValue: '' });

        await pick('Hello\n\nWorld');
        await typeMore('X');

        expect(lastContent()).toBe('Hello\n\nWorld X');
      });
    });

    describe('compared with a pick through "/"', () => {
      it.each(['Hello', '**Hello**', 'Line one\nLine two', 'Hello\n\nWorld'])(
        'leaves the same text for %j',
        async content => {
          const viaSlash = await pickThroughSlash(content);
          await openAtEnd();

          await pick(content);

          expect(lastContent()).toBe(viaSlash);
        }
      );
    });

    describe('with a "/" left before the caret', () => {
      it('searches for the text after it', async () => {
        await openAtEnd({ typed: ' /he' });

        expect(picker().props('searchKey')).toBe('he');
      });

      it('replaces it with the response', async () => {
        await openAtEnd({ typed: ' /he' });

        await pick('Hello');

        expect(lastContent()).toBe('refund Hello ');
      });
    });

    describe('when Backspace is pressed in an empty search', () => {
      it('closes the picker', async () => {
        await openAtEnd();

        picker().vm.$emit('removeTrigger');
        await nextTick();

        expect(picker().exists()).toBe(false);
      });

      it('keeps the text', async () => {
        await openAtEnd();

        picker().vm.$emit('removeTrigger');
        await nextTick();

        expect(view.state.doc.textContent).toBe('refund');
      });
    });

    describe('in a private note', () => {
      it('keeps the picker closed', async () => {
        await openAtEnd({ props: { isPrivate: true } });

        expect(picker().exists()).toBe(false);
      });
    });
  });
});
