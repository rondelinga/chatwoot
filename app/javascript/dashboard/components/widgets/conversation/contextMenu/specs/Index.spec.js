import { shallowMount } from '@vue/test-utils';
import { createStore } from 'vuex';
import ContextMenu from '../Index.vue';

vi.mock('@chatwoot/jumpbar', () => ({ useCommandBar: () => ({}) }));
vi.mock('dashboard/composables/useMutedConversations', () => ({
  useMutedConversations: () => ({ isMuted: () => false, toggleMute: vi.fn() }),
}));

const mockPermissions = vi.hoisted(() => ({ current: [] }));
vi.mock('dashboard/composables/usePolicy', () => ({
  usePolicy: () => ({
    checkPermissions: required =>
      required.some(permission => mockPermissions.current.includes(permission)),
  }),
}));

const mountMenu = permissions => {
  mockPermissions.current = permissions;
  const store = createStore({
    getters: {
      'labels/getLabels': () => [],
      'teams/getTeams': () => [],
      'inboxAssignableAgents/getUIFlags': () => ({}),
      'inboxAssignableAgents/getAssignableAgents': () => () => [],
      getCurrentUser: () => ({ id: 1 }),
      getCurrentAccountId: () => 1,
    },
    actions: { 'inboxAssignableAgents/fetch': () => {} },
  });

  return shallowMount(ContextMenu, {
    props: { chatId: 1, inboxId: 1, status: 'open' },
    global: { plugins: [store], mocks: { $t: key => key } },
  });
};

const hasDelete = wrapper =>
  wrapper
    .findAllComponents({ name: 'MenuItem' })
    .some(item => item.props('option')?.key === 'delete');

describe('conversation context menu', () => {
  it('shows delete to an administrator', () => {
    expect(hasDelete(mountMenu(['administrator']))).toBe(true);
  });

  it('hides delete from agents', () => {
    expect(hasDelete(mountMenu(['agent']))).toBe(false);
  });

  it('hides delete from custom roles', () => {
    expect(hasDelete(mountMenu(['conversation_manage', 'custom_role']))).toBe(
      false
    );
  });
});
