<script>
import CustomButton from 'shared/components/Button.vue';
import TextArea from 'shared/components/TextArea.vue';
import Spinner from 'shared/components/Spinner.vue';

export default {
  name: 'Feedback',
  components: {
    CustomButton,
    TextArea,
    Spinner,
  },
  props: {
    isUpdating: {
      type: Boolean,
      default: false,
    },
    isButtonDisabled: {
      type: Boolean,
      default: false,
    },
    selectedRating: {
      type: Number,
      default: null,
    },
    requireFeedback: {
      type: Boolean,
      default: true,
    },
    initialFeedback: {
      type: String,
      default: '',
    },
    placeholder: {
      type: String,
      default: '',
    },
  },
  emits: ['sendFeedback', 'updateFeedback'],
  data() {
    return {
      feedback: this.initialFeedback,
    };
  },
  computed: {
    isSubmitDisabled() {
      if (this.isUpdating || this.isButtonDisabled || !this.selectedRating) {
        return true;
      }
      return this.requireFeedback && !this.feedback.trim();
    },
  },
  methods: {
    onClick() {
      if (this.isSubmitDisabled) return;
      this.$emit('sendFeedback', this.feedback);
    },
    onInput(value) {
      this.$emit('updateFeedback', value);
    },
  },
};
</script>

<template>
  <div class="mt-6">
    <label class="text-base font-medium text-n-slate-12">
      {{ $t('SURVEY.FEEDBACK.LABEL') }}
    </label>
    <TextArea
      v-model="feedback"
      class="my-5"
      :placeholder="placeholder || $t('SURVEY.FEEDBACK.PLACEHOLDER')"
      @update:model-value="onInput"
    />
    <div class="flex items-center ltr:float-right rtl:float-left font-medium">
      <CustomButton :disabled="isSubmitDisabled" @click="onClick">
        <Spinner v-if="isUpdating" class="p-0" />
        {{ $t('SURVEY.FEEDBACK.BUTTON_TEXT') }}
      </CustomButton>
    </div>
  </div>
</template>
