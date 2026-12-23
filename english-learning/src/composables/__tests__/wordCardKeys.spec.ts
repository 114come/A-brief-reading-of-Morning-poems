import { describe, expect, it } from 'vitest'
import { isEditableTarget, wordCardKeyAction } from '../wordCardKeys'

describe('wordCardKeyAction 未翻卡', () => {
  it('空格翻卡', () => {
    expect(wordCardKeyAction(' ', false)).toBe('reveal')
  })

  it('未翻卡时作答键无效（必须先回忆再自评）', () => {
    expect(wordCardKeyAction('1', false)).toBeNull()
    expect(wordCardKeyAction('2', false)).toBeNull()
    expect(wordCardKeyAction('ArrowLeft', false)).toBeNull()
    expect(wordCardKeyAction('ArrowRight', false)).toBeNull()
  })

  it('P 发音翻卡前后均可', () => {
    expect(wordCardKeyAction('p', false)).toBe('speak')
    expect(wordCardKeyAction('P', true)).toBe('speak')
  })
})

describe('wordCardKeyAction 已翻卡', () => {
  it('1/← 不认识，2/→ 认识', () => {
    expect(wordCardKeyAction('1', true)).toBe('unknown')
    expect(wordCardKeyAction('ArrowLeft', true)).toBe('unknown')
    expect(wordCardKeyAction('2', true)).toBe('known')
    expect(wordCardKeyAction('ArrowRight', true)).toBe('known')
  })

  it('已翻卡后空格无动作，避免误触', () => {
    expect(wordCardKeyAction(' ', true)).toBeNull()
  })

  it('无关按键无动作', () => {
    expect(wordCardKeyAction('a', true)).toBeNull()
    expect(wordCardKeyAction('Enter', false)).toBeNull()
  })
})

describe('isEditableTarget', () => {
  it('输入框/文本域/下拉/富文本视为可编辑', () => {
    expect(isEditableTarget({ tagName: 'INPUT' })).toBe(true)
    expect(isEditableTarget({ tagName: 'textarea' })).toBe(true)
    expect(isEditableTarget({ tagName: 'SELECT' })).toBe(true)
    expect(isEditableTarget({ tagName: 'DIV', isContentEditable: true })).toBe(true)
  })

  it('普通元素与空目标不可编辑', () => {
    expect(isEditableTarget({ tagName: 'DIV' })).toBe(false)
    expect(isEditableTarget({ tagName: 'BUTTON' })).toBe(false)
    expect(isEditableTarget(null)).toBe(false)
    expect(isEditableTarget(undefined)).toBe(false)
  })
})
