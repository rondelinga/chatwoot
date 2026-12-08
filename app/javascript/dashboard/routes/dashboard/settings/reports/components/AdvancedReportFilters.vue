<script setup>
import FilterSelector from './FilterSelector.vue';

const props = defineProps({
  showGroupByFilter: { type: Boolean, default: false },
  showAgentsFilter: { type: Boolean, default: false },
  showInboxFilter: { type: Boolean, default: false },
  showTeamFilter: { type: Boolean, default: false },
  showLabelsFilter: { type: Boolean, default: false },
  showRatingFilter: { type: Boolean, default: false },
  showTimeRangeFilter: { type: Boolean, default: false },
  showBusinessHoursSwitch: { type: Boolean, default: true },
  section: { type: String, default: '' },
  extraFilters: { type: Object, default: () => ({}) },
});

const emit = defineEmits(['filterChange', 'applyExtraFilters']);

defineOptions({ inheritAttrs: false });
</script>

<template>
  <FilterSelector
    v-bind="props"
    @filter-change="emit('filterChange', $event)"
    @apply-extra-filters="emit('applyExtraFilters', $event)"
  />
</template>
