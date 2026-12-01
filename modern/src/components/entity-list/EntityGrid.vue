<script setup lang="ts" generic="T">
import SkeletonLoader from '../SkeletonLoader.vue'

defineProps<{
  items: readonly T[]
  rowKey: (item: T) => string
  loading: boolean
  skeletonCount?: number
  skeletonHeight?: string
}>()

defineSlots<{
  default(props: { item: T }): unknown
}>()
</script>

<template>
  <div v-if="loading" class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
    <SkeletonLoader
      v-for="i in (skeletonCount ?? 8)"
      :key="i"
      :height="skeletonHeight ?? '192px'"
      rounded="rounded-2xl"
    />
  </div>

  <TransitionGroup
    v-else
    tag="div"
    name="entity-card"
    class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4 relative"
  >
    <div v-for="item in items" :key="rowKey(item)" class="entity-card-item">
      <slot :item="item" />
    </div>
  </TransitionGroup>
</template>

<style scoped>
.entity-card-item { display: block; }

.entity-card-move,
.entity-card-enter-active,
.entity-card-leave-active {
  transition: opacity 250ms ease, transform 300ms cubic-bezier(0.32, 0.72, 0, 1);
}
.entity-card-enter-from {
  opacity: 0;
  transform: translateY(8px);
}
.entity-card-leave-to {
  opacity: 0;
  transform: scale(0.95);
}
.entity-card-leave-active {
  position: absolute;
  width: calc((100% - 3 * 1rem) / 4);
}
@media (max-width: 1279px) {
  .entity-card-leave-active { width: calc((100% - 2 * 1rem) / 3); }
}
@media (max-width: 1023px) {
  .entity-card-leave-active { width: calc((100% - 1rem) / 2); }
}
@media (max-width: 639px) {
  .entity-card-leave-active { width: 100%; }
}
@media (prefers-reduced-motion: reduce) {
  .entity-card-move,
  .entity-card-enter-active,
  .entity-card-leave-active {
    transition: none;
  }
}
</style>
