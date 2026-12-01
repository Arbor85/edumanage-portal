<script setup lang="ts">
import { RotateCw } from '@lucide/vue'
import ViewToggle from '../ViewToggle.vue'

defineProps<{
  search: string
  view?: string
  views?: { value: string; label: string }[]
  storageKey?: string
  loading?: boolean
  searchPlaceholder?: string
  showRefresh?: boolean
}>()

defineEmits<{
  'update:search': [val: string]
  'update:view': [val: string]
  refresh: []
}>()
</script>

<template>
  <div class="mb-4 flex items-center gap-3">
    <div class="relative flex-1">
      <span class="absolute left-3.5 top-1/2 -translate-y-1/2 text-text-muted pointer-events-none">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <circle cx="11" cy="11" r="8" stroke-width="2" />
          <path d="M21 21l-4.35-4.35" stroke-width="2" stroke-linecap="round" />
        </svg>
      </span>
      <input
        :value="search"
        :placeholder="searchPlaceholder ?? 'Search…'"
        class="w-full pl-10 pr-4 h-11 bg-surface-input border border-white/5 rounded-xl
               text-sm text-white placeholder:text-text-muted outline-none
               focus-visible:ring-2 focus-visible:ring-primary/50 transition-all"
        @input="$emit('update:search', ($event.target as HTMLInputElement).value)"
      />
    </div>
    <slot name="filters" />
    <button
      v-if="showRefresh"
      class="w-11 h-11 flex items-center justify-center rounded-xl bg-surface-input border border-white/5
             text-text-muted hover:text-white hover:border-white/10 transition-all
             disabled:opacity-50 disabled:cursor-not-allowed"
      :disabled="loading"
      aria-label="Refresh"
      @click="$emit('refresh')"
    >
      <RotateCw class="w-4 h-4" :class="{ 'animate-spin': loading }" />
    </button>
    <ViewToggle
      v-if="views && views.length > 1 && view !== undefined"
      :model-value="view"
      :options="views"
      :storage-key="storageKey"
      @update:model-value="$emit('update:view', $event)"
    />
  </div>
</template>
