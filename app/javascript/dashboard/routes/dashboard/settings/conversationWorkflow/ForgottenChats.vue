<script setup>
import { computed, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useForgottenChatsStore } from 'dashboard/stores/forgottenChats';
import WithLabel from 'v3/components/Form/WithLabel.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';
import ColorPicker from 'dashboard/components-next/colorpicker/ColorPicker.vue';

const { t } = useI18n();
const forgottenChats = useForgottenChatsStore();

const form = reactive({ ...forgottenChats.settings });
const isSaving = ref(false);

const numberFields = computed(() => [
  { key: 'warning_after', label: t('FORGOTTEN_CHATS.SETTINGS.WARNING_AFTER') },
  {
    key: 'critical_after',
    label: t('FORGOTTEN_CHATS.SETTINGS.CRITICAL_AFTER'),
  },
  {
    key: 'repeat_interval',
    label: t('FORGOTTEN_CHATS.SETTINGS.REPEAT_INTERVAL'),
  },
  {
    key: 'max_notifications',
    label: t('FORGOTTEN_CHATS.SETTINGS.MAX_NOTIFICATIONS'),
  },
]);

const colorFields = computed(() => [
  { key: 'warning_color', label: t('FORGOTTEN_CHATS.SETTINGS.WARNING_COLOR') },
  {
    key: 'critical_color',
    label: t('FORGOTTEN_CHATS.SETTINGS.CRITICAL_COLOR'),
  },
]);

const validationError = computed(() => {
  const hasInvalidNumber = numberFields.value.some(
    ({ key }) => !Number.isInteger(form[key]) || form[key] < 1
  );
  if (hasInvalidNumber) return t('FORGOTTEN_CHATS.SETTINGS.NUMBER_ERROR');
  if (form.critical_after <= form.warning_after) {
    return t('FORGOTTEN_CHATS.SETTINGS.THRESHOLD_ERROR');
  }
  return '';
});

// The store is refreshed every minute, so only a real change may replace what is being typed
watch(
  () => JSON.stringify(forgottenChats.settings),
  () => Object.assign(form, forgottenChats.settings)
);

const save = async settings => {
  isSaving.value = true;
  try {
    await forgottenChats.updateSettings(settings);
    useAlert(t('FORGOTTEN_CHATS.SETTINGS.SAVED'));
  } catch (error) {
    form.enabled = forgottenChats.settings.enabled;
    useAlert(
      error.response?.data?.message || t('FORGOTTEN_CHATS.SETTINGS.SAVE_ERROR')
    );
  } finally {
    isSaving.value = false;
  }
};

const toggle = () => save({ enabled: form.enabled });
const submit = () => {
  if (!validationError.value) save({ ...form });
};
</script>

<template>
  <div
    class="flex flex-col w-full outline-1 outline outline-n-container rounded-xl bg-n-solid-2 divide-y divide-n-weak"
  >
    <div class="flex flex-col gap-2 items-start px-5 py-4">
      <div class="flex justify-between items-center w-full">
        <h3 class="text-heading-2 text-n-slate-12">
          {{ t('FORGOTTEN_CHATS.SETTINGS.TITLE') }}
        </h3>
        <Switch v-model="form.enabled" @change="toggle" />
      </div>
      <p class="mb-0 text-body-para text-n-slate-11">
        {{ t('FORGOTTEN_CHATS.SETTINGS.NOTE') }}
      </p>
    </div>

    <!-- Not a form: the color picker button would submit it -->
    <div v-if="form.enabled" class="grid gap-5 px-5 py-4">
      <div class="grid grid-cols-1 gap-5 sm:grid-cols-2">
        <WithLabel
          v-for="{ key, label } in numberFields"
          :key="key"
          :name="key"
          :label="label"
        >
          <Input :id="key" v-model="form[key]" type="number" />
        </WithLabel>
        <WithLabel
          v-for="{ key, label } in colorFields"
          :key="key"
          :name="key"
          :label="label"
        >
          <ColorPicker v-model="form[key]" />
        </WithLabel>
      </div>
      <p v-if="validationError" class="mb-0 text-sm text-n-ruby-11">
        {{ validationError }}
      </p>
      <NextButton
        type="button"
        class="w-fit"
        :label="t('FORGOTTEN_CHATS.SETTINGS.SAVE')"
        :disabled="!!validationError"
        :is-loading="isSaving"
        @click="submit"
      />
    </div>
  </div>
</template>
