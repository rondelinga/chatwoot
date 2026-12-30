<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useVuelidate } from '@vuelidate/core';
import { email, required } from '@vuelidate/validators';
import { useAlert } from 'dashboard/composables';
import { useStore } from 'dashboard/composables/store';
import NextButton from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import SettingsFieldSection from 'dashboard/components-next/Settings/SettingsFieldSection.vue';

const props = defineProps({
  inbox: {
    type: Object,
    required: true,
  },
});

const { t } = useI18n();
const store = useStore();

const emailAddress = ref(props.inbox.email || '');
const isSaving = ref(false);

// The inbox form saves with its own Update button, so this field must not block it
const v$ = useVuelidate(
  { emailAddress: { required, email } },
  { emailAddress },
  { $stopPropagation: true }
);

const trimmedEmailAddress = computed(() => emailAddress.value.trim());

const isChanged = computed(
  () => trimmedEmailAddress.value !== props.inbox.email
);

const errorMessage = computed(() =>
  v$.value.emailAddress.$error
    ? t('INBOX_MGMT.SETTINGS_POPUP.EMAIL_ADDRESS.ERROR')
    : ''
);

watch(
  () => props.inbox.email,
  value => {
    emailAddress.value = value || '';
    v$.value.$reset();
  }
);

const saveEmailAddress = async () => {
  emailAddress.value = trimmedEmailAddress.value;
  v$.value.$touch();
  if (v$.value.$invalid || !isChanged.value) return;

  isSaving.value = true;
  try {
    await store.dispatch('inboxes/updateInbox', {
      id: props.inbox.id,
      formData: false,
      channel: { email: emailAddress.value },
    });
    useAlert(t('INBOX_MGMT.EDIT.API.SUCCESS_MESSAGE'));
  } catch (error) {
    useAlert(error.message || t('INBOX_MGMT.EDIT.API.ERROR_MESSAGE'));
  } finally {
    isSaving.value = false;
  }
};
</script>

<template>
  <SettingsFieldSection
    :label="t('INBOX_MGMT.SETTINGS_POPUP.EMAIL_ADDRESS.LABEL')"
    :help-text="t('INBOX_MGMT.SETTINGS_POPUP.EMAIL_ADDRESS.HELP_TEXT')"
  >
    <div class="flex items-start gap-2">
      <div class="flex-1 min-w-0">
        <Input
          v-model="emailAddress"
          type="email"
          :message="errorMessage"
          :message-type="errorMessage ? 'error' : 'info'"
          @blur="v$.emailAddress.$touch"
          @enter="saveEmailAddress"
        />
      </div>
      <NextButton
        :label="t('INBOX_MGMT.SETTINGS_POPUP.EMAIL_ADDRESS.SAVE')"
        :disabled="!isChanged"
        :is-loading="isSaving"
        class="flex-shrink-0"
        @click="saveEmailAddress"
      />
    </div>
  </SettingsFieldSection>
</template>
