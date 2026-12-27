type Props = { name: string; label: string; unit: string; max: number; initialValue?: string | number }

export function PriceField({ name, label, unit, max, initialValue }: Props) {
  return (
    <div className="field">
      <label htmlFor={name}>{label}</label>
      <div className="with-unit">
        <input
          id={name}
          name={name}
          type="number"
          inputMode="decimal"
          step="any"
          min="0"
          max={max}
          defaultValue={initialValue}
          required
        />
        <span>{unit}</span>
      </div>
    </div>
  )
}
