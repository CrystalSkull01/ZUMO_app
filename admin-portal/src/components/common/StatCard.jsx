
import './StatCard.css'

function StatCard({ title, value, description, icon, color = 'green' }) {
  return (
    <div className="stat-card">
      <div className={`stat-icon ${color}`}>
        {icon}
      </div>

      <div className="stat-information">
        <p className="stat-title">{title}</p>
        <h3 className="stat-value">{value}</h3>
        {description && (
          <span className="stat-description">{description}</span>
        )}
      </div>
    </div>
  )
}

export default StatCard
