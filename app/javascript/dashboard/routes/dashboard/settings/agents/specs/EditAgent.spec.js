import { shallowMount, flushPromises } from '@vue/test-utils';
import { createStore } from 'vuex';
import EditAgent from '../EditAgent.vue';
import EditAgentAssignments from '../EditAgentAssignments.vue';

vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));
vi.mock('vue-i18n', async importOriginal => ({
  ...(await importOriginal()),
  useI18n: () => ({ t: key => key }),
}));

const update = vi.fn();

const mountForm = () =>
  shallowMount(EditAgent, {
    props: { id: 7, name: 'Agent', type: 'agent', availability: 'online' },
    global: {
      plugins: [
        createStore({
          getters: {
            'agents/getUIFlags': () => ({}),
            'customRole/getCustomRoles': () => [],
          },
          actions: { 'agents/update': (_, payload) => update(payload) },
        }),
      ],
      mocks: { $t: key => key },
      stubs: { 'woot-modal-header': true },
    },
  });

const save = async wrapper => {
  await wrapper.find('form').trigger('submit');
  await flushPromises();
  return update.mock.calls.at(-1)[0];
};

describe('EditAgent', () => {
  beforeEach(() => update.mockReset());

  it('leaves assignments out when saved before they are loaded', async () => {
    const payload = await save(mountForm());

    expect(payload.inbox_ids).toBeUndefined();
    expect(payload.team_ids).toBeUndefined();
  });

  it('sends the loaded assignments', async () => {
    const wrapper = mountForm();
    const assignments = wrapper.findComponent(EditAgentAssignments);
    assignments.vm.$emit('update:inboxes', [{ id: 1 }, { id: 2 }]);
    assignments.vm.$emit('update:teams', []);

    const payload = await save(wrapper);

    expect(payload.inbox_ids).toEqual([1, 2]);
    expect(payload.team_ids).toEqual([]);
  });
});
