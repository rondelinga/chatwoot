import { mount } from '@vue/test-utils';
import { describe, expect, it } from 'vitest';
import { createStore } from 'vuex';
import ReplyBottomPanel from './ReplyBottomPanel.vue';

const mountPanel = ({
  props = {},
  enabledFeatures = ['canned_responses'],
} = {}) => {
  const store = createStore({
    getters: {
      getCurrentAccountId: () => 1,
      getUISettings: () => ({}),
      'accounts/isFeatureEnabledonAccount': () => (_accountId, feature) =>
        enabledFeatures.includes(feature),
      'integrations/getUIFlags': () => ({ isFetching: false }),
    },
  });

  return mount(ReplyBottomPanel, {
    props: { conversationId: 1, portalSlug: '', ...props },
    global: {
      plugins: [store],
      stubs: { RequestContactInfoButton: true, VideoCallButton: true },
    },
  });
};

const cannedResponsesButton = wrapper =>
  wrapper.find('button[icon="i-ph-chat-teardrop-text"]');

describe('ReplyBottomPanel', () => {
  describe('canned responses button', () => {
    it('opens the canned responses picker', async () => {
      const wrapper = mountPanel();

      await cannedResponsesButton(wrapper).trigger('click');

      expect(wrapper.emitted('openCannedResponses')).toHaveLength(1);
    });

    describe('in a private note', () => {
      it('is hidden', () => {
        const wrapper = mountPanel({ props: { isOnPrivateNote: true } });

        expect(cannedResponsesButton(wrapper).exists()).toBe(false);
      });
    });

    describe('when the editor is disabled', () => {
      it('is hidden', () => {
        const wrapper = mountPanel({ props: { isEditorDisabled: true } });

        expect(cannedResponsesButton(wrapper).exists()).toBe(false);
      });
    });

    describe('while audio is recorded', () => {
      it('is hidden', () => {
        const wrapper = mountPanel({ props: { isRecordingAudio: true } });

        expect(cannedResponsesButton(wrapper).exists()).toBe(false);
      });
    });

    describe('without the canned responses feature', () => {
      it('is hidden', () => {
        const wrapper = mountPanel({ enabledFeatures: [] });

        expect(cannedResponsesButton(wrapper).exists()).toBe(false);
      });
    });
  });
});
