
import { NavLink } from 'react-router-dom'
import './Sidebar.css'

const navigation = [
  {
    title: 'OVERVIEW',
    items: [
      { name: 'Dashboard', path: '/', icon: '⌂' },
    ],
  },
  {
    title: 'ZOO MANAGEMENT',
    items: [
      { name: 'Animals', path: '/animals', icon: '♧' },
      { name: 'Species', path: '/species', icon: '◈' },
      { name: 'Categories', path: '/categories', icon: '▦' },
      { name: 'Enclosures', path: '/enclosures', icon: '⌑' },
      { name: 'Map Locations', path: '/map-locations', icon: '⌖' },
    ],
  },
  {
    title: 'ENGAGEMENT',
    items: [
      { name: 'Animal Cards', path: '/animal-cards', icon: '▧' },
      { name: 'Badges', path: '/badges', icon: '◇' },
      { name: 'Events', path: '/events', icon: '▣' },
      { name: 'Zoo History', path: '/zoo-history', icon: '◷' },
    ],
  },
  {
    title: 'ADMINISTRATION',
    items: [
      { name: 'Visitor Reports', path: '/visitor-reports', icon: '▤' },
      { name: 'Users', path: '/users', icon: '♙' },
    ],
  },
]

function Sidebar() {
  return (
    <aside className="sidebar">
      <div className="sidebar-brand">
        <div className="brand-logo">Z</div>

        <div className="brand-info">
          <h2>ZUMO</h2>
          <span>Zoo Management</span>
        </div>
      </div>

      <div className="sidebar-divider" />

      <nav className="sidebar-navigation">
        {navigation.map((section) => (
          <div className="nav-section" key={section.title}>
            <p className="nav-section-title">{section.title}</p>

            {section.items.map((item) => (
              <NavLink
                key={item.path}
                to={item.path}
                end={item.path === '/'}
                className={({ isActive }) =>
                  `nav-link ${isActive ? 'active' : ''}`
                }
              >
                <span className="nav-icon">{item.icon}</span>
                <span>{item.name}</span>
              </NavLink>
            ))}
          </div>
        ))}
      </nav>

      <div className="sidebar-footer">
        <div className="sidebar-footer-icon">✦</div>
        <div>
          <strong>ZUMO Admin</strong>
          <span>Management Portal</span>
        </div>
      </div>
    </aside>
  )
}

export default Sidebar
