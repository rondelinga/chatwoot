import { flushPromises, shallowMount } from '@vue/test-utils';
import { createStore } from 'vuex';
import FilterSelector from '../FilterSelector.vue';
import ReportsFiltersTimeRange from '../Filters/TimeRange.vue';
import ReportFilterPresets from '../ReportFilterPresets.vue';
import { DATE_RANGE_OPTIONS, GROUP_BY_OPTIONS } from '../../constants';

const agents = [
  { id: 1, name: 'Alice' },
  { id: 2, name: 'Bob' },
];
const inboxes = [{ id: 3, name: 'Website' }];

describe('FilterSelector.vue', () => {
  let store;
  let entityActions;

  const createTestStore = (reportFilters = {}) => {
    entityActions = {
      'agents/get': vi.fn(),
      'inboxes/get': vi.fn(),
      'teams/get': vi.fn(),
      'labels/get': vi.fn(),
    };
    return createStore({
      state: { reportFilters },
      getters: {
        getReportFilters: state => state.reportFilters,
        'agents/getAgents': () => agents,
        'inboxes/getInboxes': () => inboxes,
        'teams/getTeams': () => [],
        'labels/getLabels': () => [],
      },
      mutations: {
        setReportFilters(state, filters) {
          state.reportFilters = { ...state.reportFilters, ...filters };
        },
      },
      actions: {
        updateReportFilters: ({ commit }, filters) =>
          commit('setReportFilters', filters),
        ...entityActions,
      },
    });
  };

  const mountComponent = (props = {}) =>
    shallowMount(FilterSelector, {
      props,
      global: { plugins: [store] },
    });

  const lastPayload = wrapper => wrapper.emitted('filterChange').at(-1)[0];

  beforeEach(() => {
    store = createTestStore();
  });

  it('emits today with hourly grouping and the full day in UTC on mount', () => {
    const wrapper = mountComponent({ showGroupByFilter: true });
    const now = new Date();
    const dayStart =
      Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()) / 1000;

    expect(lastPayload(wrapper)).toMatchObject({
      from: dayStart,
      to: dayStart + 23 * 3600 + 59 * 60,
      groupBy: GROUP_BY_OPTIONS.HOUR,
      businessHours: false,
      selectedAgents: [],
      selectedInbox: [],
      selectedTeam: [],
      timeRange: { since: '00:00', until: '23:59' },
    });
  });

  it('applies the time range to from and to', async () => {
    const wrapper = mountComponent({ showTimeRangeFilter: true });
    const initial = lastPayload(wrapper);

    wrapper
      .findComponent(ReportsFiltersTimeRange)
      .vm.$emit('timeRangeChanged', { since: '09:00', until: '18:30' });
    await wrapper.vm.$nextTick();

    const payload = lastPayload(wrapper);
    expect(payload.timeRange).toEqual({ since: '09:00', until: '18:30' });
    expect(payload.from).toBe(initial.from + 9 * 3600);
    expect(payload.to).toBe(initial.from + 18 * 3600 + 30 * 60);
  });

  it('restores chip-style saved ranges from the store', () => {
    store = createTestStore({
      selectedDateRange: 'today',
      selectedGroupByFilter: { id: 5, period: 'hour' },
      selectedAgents: [agents[0]],
      selectedTimeRange: { since: '08:00', until: '17:00' },
    });

    const wrapper = mountComponent({ showAgentsFilter: true });

    expect(lastPayload(wrapper)).toMatchObject({
      groupBy: GROUP_BY_OPTIONS.HOUR,
      selectedAgents: [agents[0]],
      timeRange: { since: '08:00', until: '17:00' },
    });
    expect(wrapper.vm.selectedDateRange).toEqual(DATE_RANGE_OPTIONS.TODAY);
  });

  it('shows presets only for pages with a section', () => {
    expect(mountComponent().findComponent(ReportFilterPresets).exists()).toBe(
      false
    );
    expect(
      mountComponent({ section: 'conversation' })
        .findComponent(ReportFilterPresets)
        .exists()
    ).toBe(true);
  });

  it('applies a preset saved by the previous filter UI', async () => {
    const wrapper = mountComponent({
      section: 'conversation',
      showAgentsFilter: true,
      showInboxFilter: true,
    });

    wrapper.findComponent(ReportFilterPresets).vm.$emit('apply', {
      dateRangeId: 'CUSTOM_DATE_RANGE',
      customDateRange: ['2024-01-01T00:00:00.000Z', '2024-02-15T00:00:00.000Z'],
      groupById: 'WEEK',
      businessHours: true,
      timeRange: { since: '09:00', until: '18:00' },
      agentIds: [1],
      inboxIds: [3],
    });
    await flushPromises();

    expect(lastPayload(wrapper)).toMatchObject({
      from: Date.UTC(2024, 0, 1, 9) / 1000,
      to: Date.UTC(2024, 1, 15, 18) / 1000,
      groupBy: GROUP_BY_OPTIONS.WEEK,
      businessHours: true,
      selectedAgents: [agents[0]],
      selectedInbox: inboxes,
      timeRange: { since: '09:00', until: '18:00' },
    });
  });
});
