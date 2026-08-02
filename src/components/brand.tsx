export function Brand({ compact = false }: { compact?: boolean }) {
  return (
    <div className={`brand ${compact ? "brand-compact" : ""}`}>
      <div className="crest"><span>LB</span></div>
      <div><strong>LORD<br/>BYRON</strong><small>SCHOOL</small></div>
    </div>
  );
}
