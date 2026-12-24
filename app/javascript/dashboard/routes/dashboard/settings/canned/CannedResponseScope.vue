<script setup>
import { computed, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import { provideDropdownTeleport } from 'dashboard/components-next/dropdown-menu/base/provider';

import MultiSelect from 'dashboard/components-next/filter/inputs/MultiSelect.vue';

const props = defineProps({
  isAdministrator: { type: Boolean, default: false },
});

// { user_ids: [], team_ids: [], inbox_ids: [] }
const scope = defineModel({ type: Object, required: true });

provideDropdownTeleport();

const { t } = useI18n();
const store = useStore();
const agents = useMapGetter('agents/getAgents');
const teams = useMapGetter('teams/getTeams');
const inboxes = useMapGetter('inboxes/getInboxes');

const selection = (key, records) =>
  computed({
    get: () =>
      records.value.filter(record => scope.value[key].includes(record.id)),
    set: selected => {
      scope.value = { ...scope.value, [key]: selected.map(({ id }) => id) };
    },
  });

const selectedUsers = selection('user_ids', agents);
const selectedTeams = selection('team_ids', teams);
const selectedInboxes = selection('inbox_ids', inboxes);

onMounted(() => {
  if (props.isAdministrator) {
    store.dispatch('agents/get');
    store.dispatch('teams/get');
  }
  store.dispatch('inboxes/get');
});
</script>

<template>
  <div class="flex flex-col gap-2">
    <span class="text-heading-3 text-n-slate-12">
      {{ t('CANNED_MGMT.ADD.FORM.SCOPE.LABEL') }}
    </span>
    <template v-if="isAdministrator">
      <div class="flex flex-col gap-1">
        <span class="text-label-small text-n-slate-11">
          {{ t('CANNED_MGMT.ADD.FORM.SCOPE.USER') }}
        </span>
        <MultiSelect v-model="selectedUsers" :options="agents" />
      </div>
      <div class="flex flex-col gap-1">
        <span class="text-label-small text-n-slate-11">
          {{ t('CANNED_MGMT.ADD.FORM.SCOPE.TEAM') }}
        </span>
        <MultiSelect v-model="selectedTeams" :options="teams" />
      </div>
    </template>
    <div class="flex flex-col gap-1">
      <span class="text-label-small text-n-slate-11">
        {{ t('CANNED_MGMT.ADD.FORM.SCOPE.INBOX') }}
      </span>
      <MultiSelect v-model="selectedInboxes" :options="inboxes" />
    </div>
  </div>
</template>
