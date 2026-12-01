<script setup lang="ts">
import { coverFor } from '../../utils/entityCover'

const props = defineProps<{
  coverSeed: string | null | undefined
  cardHeight?: string
  coverHeight?: string
}>()

defineEmits<{ click: [] }>()

const cardH = props.cardHeight ?? 'h-48'
const coverH = props.coverHeight ?? 'h-24'
</script>

<template>
  <div
    class="group relative bg-surface-card border border-white/5 rounded-2xl overflow-hidden flex flex-col
           cursor-pointer
           hover:-translate-y-1 hover:ring-1 hover:ring-white/10 hover:shadow-xl
           active:scale-[0.99] transition-all"
    :class="cardH"
    @click="$emit('click')"
  >
    <div
      class="relative flex items-center justify-center"
      :class="coverH"
      :style="{ background: coverFor(coverSeed) }"
    >
      <slot name="cover-icon" />

      <div v-if="$slots['cover-badge']" class="absolute top-2 left-2">
        <slot name="cover-badge" />
      </div>

      <div
        v-if="$slots['cover-actions']"
        class="absolute top-2 right-2 flex gap-1 opacity-0 group-hover:opacity-100 focus-within:opacity-100
               md:opacity-0 max-md:opacity-100 transition-opacity"
        @click.stop
      >
        <slot name="cover-actions" />
      </div>
    </div>

    <div class="flex-1 min-w-0 p-4 flex flex-col">
      <slot name="title" />
      <slot name="meta" />
      <div v-if="$slots.footer" class="mt-auto pt-2" @click.stop>
        <slot name="footer" />
      </div>
    </div>
  </div>
</template>
