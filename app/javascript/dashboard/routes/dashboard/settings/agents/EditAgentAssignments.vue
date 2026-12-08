<script setup>
import { ref, onMounted } from 'vue';
import { useStore } from 'dashboard/composables/store';
import MultiSelect from 'dashboard/components-next/filter/inputs/MultiSelect.vue';
import { provideDropdownTeleport } from 'dashboard/components-next/dropdown-menu/base/provider';

const props = defineProps({
  agentId: {
    type: Number,
    required: true,
  },
});

const selectedInboxes = defineModel('inboxes', {
  type: Array,
  default: () => [],
});
const selectedTeams = defineModel('teams', {
  type: Array,
  default: () => [],
});

provideDropdownTeleport();

const store = useStore();
const inboxList = ref([]);
const teamList = ref([]);

onMounted(async () => {
  await store.dispatch('inboxes/get');
  inboxList.value = store.getters['inboxes/getInboxes'];
  selectedInboxes.value = await store.dispatch(
    'agents/getInboxes',
    props.agentId
  );

  await store.dispatch('teams/get');
  teamList.value = store.getters['teams/getTeams'];
  selectedTeams.value = await store.dispatch('agents/getTeams', props.agentId);
});
</script>

<template>
  <div class="w-full">
    <label class="mb-1">
      {{ $t('PROFILE_SETTINGS.FORM.INBOX.LABEL') }}
    </label>
    <MultiSelect
      v-model="selectedInboxes"
      :options="inboxList"
      dropdown-max-height="max-h-48"
    />
  </div>

  <div class="w-full">
    <label class="mb-1">
      {{ $t('PROFILE_SETTINGS.FORM.TEAM.LABEL') }}
    </label>
    <MultiSelect
      v-model="selectedTeams"
      :options="teamList"
      dropdown-max-height="max-h-48"
    />
  </div>
</template>
