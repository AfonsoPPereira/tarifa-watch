import { useEffect, useRef } from 'react'

// Replacing part of the page removes the button that was just used, and keyboard
// and screen reader users would start again from the top. This moves focus to the
// element with the returned ref. An undefined view is still loading: the first
// view after it does not take focus, and neither does anything else in use.
export function useFocusOnChange<T extends HTMLElement>(view: string | undefined) {
  const element = useRef<T>(null)
  const previous = useRef(view)

  useEffect(() => {
    const hasChanged = previous.current !== undefined && previous.current !== view
    previous.current = view
    if (hasChanged && document.activeElement === document.body) element.current?.focus()
  }, [view])

  return element
}
