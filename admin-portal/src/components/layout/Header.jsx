
import { useLocation } from 'react-router-dom'
import './Header.css'

const pageTitles = {
  '/': 'Dashboard',
  '/animals': 'Animal Management',
  '/species': 'Species Management',
  '/categories': 'Category Management',
  '/enclosures': 'Enclosure Management',
  '/map-locations': 'Map Locations',
  '/animal-cards': 'Animal Cards',
  '/badges': 'Badge Management',
  '/events': 'Events Management',
  '/zoo-history': 'Zoo History',
  '/visitor-reports': 'Visitor Reports',
  '/users': 'User Management',
}

function Header() {
  const location = useLocation()
  const pageTitle = pageTitles[location.pathname] || 'Administration'

  return (
    <header className="main-header">
      <div className="header-title">
        <span className="header-subtitle">ZUMO ADMINISTRATION</span>
        <h1>{pageTitle}</h1>
      </div>

      <div className="header-actions">
        <button
          type="button"
          className="notification-button"
          aria-label="Notifications"
        >
          ♧
          <span className="notification-dot" />
        </button>

        <div className="header-divider" />

        <div className="header-user">
          <div className="header-avatar">A</div>

          <div className="header-user-info">
            <strong>Administrator</strong>
            <span>System Admin</span>
          </div>
        </div>
      </div>
    </header>
  )
}

export default Header
