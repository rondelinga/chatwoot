import { flushPromises, mount } from '@vue/test-utils';
import { createStore } from 'vuex';
import InboxPriorityCollaborators from '../InboxPriorityCollaborators.vue';
import InboxManualMembersAPI from 'dashboard/api/inboxManualMembers';

const { alert } = vi.hoisted(() => ({
  alert: vi.fn(),
}));

vi.mock('dashboard/composables', () => ({ useAlert: alert }));
vi.mock('dashboard/api/inboxPriorityMembers', () => ({
  default: { update: vi.fn().mockResolvedValue({}) },
}));
vi.mock('dashboard/api/inboxManualMembers', () => ({
  default: {
    create: vi.fn().mockResolvedValue({}),
    delete: vi.fn().mockResolvedValue({}),
  },
}));

const teamAgent = { id: 1, name: 'Team Agent', email: 'team@example.com' };
const manualAgent = {
  id: 2,
  name: 'Manual Agent',
  email: 'manual@example.com',
  manual: true,
};
const availableAgent = {
  id: 3,
  name: 'Available Agent',
  email: 'available@example.com',
};

const mountPage = (agents = [teamAgent, manualAgent]) => {
  const store = createStore({
    modules: {
      agents: {
        namespaced: true,
        getters: {
          getAgents: () => [teamAgent, manualAgent, availableAgent],
        },
        actions: {
          get: vi.fn().mockResolvedValue([]),
        },
      },
    },
  });

  return mount(InboxPriorityCollaborators, {
    props: { inbox: { id: 11 }, agents },
    global: {
      plugins: [store],
      stubs: { Icon: true, NextButton: false },
    },
  });
};

describe('InboxPriorityCollaborators', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    InboxManualMembersAPI.create.mockResolvedValue({});
    InboxManualMembersAPI.delete.mockResolvedValue({});
  });

  it('lists manually added collaborators in a separate row and lets them be removed', async () => {
    const wrapper = mountPage();

    expect(wrapper.text()).toContain('INBOX_MGMT.TEAMS.MANUAL.BADGE');
    expect(wrapper.text()).toContain('Manual Agent');
    expect(wrapper.text()).toContain('Team Agent');
    expect(
      wrapper.findAll('button[aria-label="INBOX_MGMT.TEAMS.MANUAL.REMOVE"]')
    ).toHaveLength(1);

    await wrapper
      .get('button[aria-label="INBOX_MGMT.TEAMS.MANUAL.REMOVE"]')
      .trigger('click');
    await flushPromises();

    expect(InboxManualMembersAPI.delete).toHaveBeenCalledWith({
      inboxId: 11,
      userIds: [2],
    });
    expect(wrapper.emitted('refresh')).toBeTruthy();
  });

  it('adds a selected agent as a manual collaborator', async () => {
    const wrapper = mountPage();
    const buttonByLabel = label =>
      wrapper.findAll('button').find(button => button.text().includes(label));

    await buttonByLabel('INBOX_MGMT.TEAMS.MANUAL.BUTTON').trigger('click');
    await flushPromises();

    await wrapper.get('#manual-collaborator-3').setValue(true);
    await buttonByLabel('INBOX_MGMT.TEAMS.MANUAL.ADD').trigger('click');
    await flushPromises();

    expect(InboxManualMembersAPI.create).toHaveBeenCalledWith({
      inboxId: 11,
      userIds: [3],
    });
    expect(wrapper.emitted('refresh')).toBeTruthy();
  });

  it('keeps a priority manual agent in both rows and only allows remove from Added manually', () => {
    const dualAgent = {
      id: 4,
      name: 'Dual Agent',
      email: 'dual@example.com',
      manual: true,
      urgent: true,
    };
    const wrapper = mountPage([teamAgent, dualAgent]);

    expect(wrapper.text()).toContain('INBOX_MGMT.TEAMS.URGENT.PRIORITY_FOR');
    expect(wrapper.text()).toContain('INBOX_MGMT.TEAMS.MANUAL.BADGE');
    expect(wrapper.text().match(/Dual Agent/g)).toHaveLength(2);
    expect(wrapper.text()).toContain('INBOX_MGMT.TEAMS.MANUAL.CHIP_HINT');
    expect(wrapper.text()).toContain('INBOX_MGMT.TEAMS.URGENT.CHIP_HINT');
    expect(
      wrapper.findAll('button[aria-label="INBOX_MGMT.TEAMS.MANUAL.REMOVE"]')
    ).toHaveLength(1);
  });
});
