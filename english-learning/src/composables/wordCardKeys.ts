/**
 * 单词卡键盘快捷键映射（纯函数，便于单测）。
 *
 * - 空格：翻卡（显示释义）；已翻卡时无动作，避免误触作答
 * - 1 / ←：不认识（仅翻卡后）
 * - 2 / →：认识（仅翻卡后）
 * - P：发音（翻卡前后均可）
 */
export type WordCardAction = 'reveal' | 'unknown' | 'known' | 'speak' | null

export function wordCardKeyAction(key: string, revealed: boolean): WordCardAction {
  if (key === ' ' || key === 'Spacebar') return revealed ? null : 'reveal'
  if (key === 'p' || key === 'P') return 'speak'
  if (!revealed) return null
  if (key === '1' || key === 'ArrowLeft') return 'unknown'
  if (key === '2' || key === 'ArrowRight') return 'known'
  return null
}

/** 事件目标是否为可编辑元素（输入框/文本域/下拉/富文本），是则不触发快捷键 */
export function isEditableTarget(target: unknown): boolean {
  if (!target || typeof target !== 'object') return false
  const el = target as { tagName?: unknown; isContentEditable?: unknown }
  if (el.isContentEditable === true) return true
  const tag = typeof el.tagName === 'string' ? el.tagName.toUpperCase() : ''
  return tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT'
}
