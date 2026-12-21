
import { Routes, Route } from 'react-router-dom'

import Sidebar from './components/layout/Sidebar'
import Header from './components/layout/Header'

import './App.css'

function Dashboard() {
  return (
    <div className="page-content">
      <h2>Welcome to ZUMO</h2>
      <p>
        Manage zoo operations, animal information and visitor activities
        from one place.
      </p>
    </div>
  )
}

function Placeholder({ title }) {
  return (
    <div className="page-content">
      <h2>{title}</h2>
      <p>This management section will be developed soon.</p>
    </div>
  )
}

function App() {
  return (
    <div className="app-layout">
      <Sidebar />

      <div className="main-area">
        <Header />

        <main className="main-content">
          <Routes>
            <Route path="/" element={<Dashboard />} />
            <Route path="/animals" element={<Placeholder title="Animals" />} />
            <Route path="/species" element={<Placeholder title="Species" />} />
            <Route path="/categories" element={<Placeholder title="Categories" />} />
            <Route path="/enclosures" element={<Placeholder title="Enclosures" />} />
            <Route path="/map-locations" element={<Placeholder title="Map Locations" />} />
            <Route path="/animal-cards" element={<Placeholder title="Animal Cards" />} />
            <Route path="/badges" element={<Placeholder title="Badges" />} />
            <Route path="/events" element={<Placeholder title="Events" />} />
            <Route path="/zoo-history" element={<Placeholder title="Zoo History" />} />
            <Route path="/visitor-reports" element={<Placeholder title="Visitor Reports" />} />
            <Route path="/users" element={<Placeholder title="Users" />} />
          </Routes>
        </main>
      </div>
    </div>
  )
}

export default App
