import { shallowMount } from '@vue/test-utils';
import { createStore } from 'vuex';
import AdvancedReportFilters from '../AdvancedReportFilters.vue';
import FilterSelector from '../FilterSelector.vue';

describe('AdvancedReportFilters.vue', () => {
  const mountComponent = (props = {}) =>
    shallowMount(AdvancedReportFilters, {
      props,
      global: {
        plugins: [
          createStore({
            getters: { getReportFilters: () => ({}) },
            actions: { updateReportFilters: vi.fn() },
          }),
        ],
      },
    });

  it('renders FilterSelector with the page props and events', () => {
    const wrapper = mountComponent({
      section: 'conversation',
      showAgentsFilter: true,
      extraFilters: { rating: 4 },
    });
    const filters = wrapper.findComponent(FilterSelector);

    expect(filters.exists()).toBe(true);
    expect(filters.props('section')).toBe('conversation');
    expect(filters.props('showAgentsFilter')).toBe(true);
    expect(filters.props('extraFilters')).toEqual({ rating: 4 });
  });

  it('forwards filter events from FilterSelector', () => {
    const wrapper = mountComponent();
    const payload = { from: 1, to: 2 };

    wrapper.findComponent(FilterSelector).vm.$emit('filterChange', payload);
    wrapper
      .findComponent(FilterSelector)
      .vm.$emit('applyExtraFilters', { rating: 5 });

    expect(wrapper.emitted('filterChange')[0]).toEqual([payload]);
    expect(wrapper.emitted('applyExtraFilters')[0]).toEqual([{ rating: 5 }]);
  });
});
