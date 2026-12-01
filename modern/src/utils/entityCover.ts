const COVERS = [
  'linear-gradient(145deg,#00C896 0%,#00876A 100%)',
  'linear-gradient(145deg,#3B82F6 0%,#1E3A8A 100%)',
  'linear-gradient(145deg,#8B5CF6 0%,#5B21B6 100%)',
  'linear-gradient(145deg,#F59E0B 0%,#B45309 100%)',
  'linear-gradient(145deg,#F43F5E 0%,#9F1239 100%)',
]

export function coverFor(name: string | undefined | null): string {
  let h = 0
  for (const c of name ?? '') h = (h * 31 + c.charCodeAt(0)) | 0
  return COVERS[Math.abs(h) % COVERS.length]
}
