<script setup>
import { useForgottenChatsMonitor } from 'dashboard/composables/useForgottenChatsMonitor';

useForgottenChatsMonitor();
</script>

<template>
  <slot />
</template>
