<script setup lang="ts" generic="T">
import { ref, computed } from 'vue'
import { ChevronUp, ChevronDown, ChevronsUpDown } from '@lucide/vue'
import SkeletonLoader from '../SkeletonLoader.vue'

export interface EntityColumn<T> {
  key: string
  label: string
  align?: 'left' | 'right' | 'center'
  sortable?: boolean
  class?: string
  sortFn?: (a: T, b: T) => number
}

const props = defineProps<{
  items: readonly T[]
  columns: EntityColumn<T>[]
  rowKey: (item: T) => string
  loading: boolean
  skeletonRows?: number
}>()

const emit = defineEmits<{ rowClick: [item: T] }>()

defineSlots<{
  [key: `cell-${string}`]: (props: { item: T }) => unknown
  actions?: (props: { item: T }) => unknown
}>()

const sortKey = ref<string | null>(null)
const sortDir = ref<'asc' | 'desc'>('asc')

function toggleSort(col: EntityColumn<T>) {
  if (!col.sortable) return
  if (sortKey.value === col.key) {
    sortDir.value = sortDir.value === 'asc' ? 'desc' : 'asc'
  } else {
    sortKey.value = col.key
    sortDir.value = 'asc'
  }
}

const sorted = computed<readonly T[]>(() => {
  if (!sortKey.value) return props.items
  const col = props.columns.find((c) => c.key === sortKey.value)
  if (!col?.sortable) return props.items
  const sign = sortDir.value === 'asc' ? 1 : -1
  const sortFn = col.sortFn
  return [...props.items].sort((a, b) => {
    if (sortFn) return sortFn(a, b) * sign
    const av = (a as Record<string, unknown>)[col.key]
    const bv = (b as Record<string, unknown>)[col.key]
    if (typeof av === 'number' && typeof bv === 'number') return (av - bv) * sign
    return String(av ?? '').localeCompare(String(bv ?? '')) * sign
  })
})

function alignClass(col: EntityColumn<T>) {
  if (col.align === 'right') return 'text-right'
  if (col.align === 'center') return 'text-center'
  return 'text-left'
}
</script>

<template>
  <div class="bg-surface-card border border-white/5 rounded-2xl overflow-hidden">
    <div class="overflow-x-auto custom-scrollbar">
      <table class="w-full text-sm">
        <thead class="bg-white/5">
          <tr class="text-xs font-bold tracking-widest uppercase text-text-muted">
            <th
              v-for="col in columns"
              :key="col.key"
              class="px-4 py-3 font-bold whitespace-nowrap"
              :class="[alignClass(col), col.class]"
            >
              <button
                v-if="col.sortable"
                class="inline-flex items-center gap-1.5 hover:text-white transition-colors"
                @click="toggleSort(col)"
              >
                <span>{{ col.label }}</span>
                <ChevronUp v-if="sortKey === col.key && sortDir === 'asc'" class="w-3.5 h-3.5 text-primary" />
                <ChevronDown v-else-if="sortKey === col.key && sortDir === 'desc'" class="w-3.5 h-3.5 text-primary" />
                <ChevronsUpDown v-else class="w-3.5 h-3.5 opacity-50" />
              </button>
              <span v-else>{{ col.label }}</span>
            </th>
            <th v-if="$slots.actions" class="px-4 py-3 font-bold text-right w-20">Actions</th>
          </tr>
        </thead>
        <tbody v-if="loading">
          <tr v-for="i in (skeletonRows ?? 6)" :key="`sk-${i}`" class="border-t border-white/5">
            <td v-for="col in columns" :key="col.key" class="px-4 py-3">
              <SkeletonLoader height="20px" rounded="rounded-md" />
            </td>
            <td v-if="$slots.actions" class="px-4 py-3">
              <SkeletonLoader height="20px" rounded="rounded-md" />
            </td>
          </tr>
        </tbody>
        <TransitionGroup v-else tag="tbody" name="entity-row">
          <tr
            v-for="item in sorted"
            :key="rowKey(item)"
            class="border-t border-white/5 cursor-pointer hover:bg-white/5 transition-colors"
            @click="emit('rowClick', item)"
          >
            <td
              v-for="col in columns"
              :key="col.key"
              class="px-4 py-3"
              :class="[alignClass(col), col.class]"
            >
              <slot :name="`cell-${col.key}`" :item="item">
                <span class="text-text-secondary">{{ (item as Record<string, unknown>)[col.key] ?? '—' }}</span>
              </slot>
            </td>
            <td v-if="$slots.actions" class="px-4 py-3 text-right" @click.stop>
              <slot name="actions" :item="item" />
            </td>
          </tr>
        </TransitionGroup>
      </table>
    </div>
  </div>
</template>

<style scoped>
.entity-row-move,
.entity-row-enter-active,
.entity-row-leave-active {
  transition: opacity 200ms ease, transform 250ms cubic-bezier(0.32, 0.72, 0, 1);
}
.entity-row-enter-from,
.entity-row-leave-to {
  opacity: 0;
  transform: translateX(-12px);
}
@media (prefers-reduced-motion: reduce) {
  .entity-row-move,
  .entity-row-enter-active,
  .entity-row-leave-active {
    transition: none;
  }
}
</style>
