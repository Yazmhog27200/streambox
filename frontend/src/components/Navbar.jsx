import { Link } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';

export default function Navbar() {
  const { user, logout, token } = useAuth();

  return (
    <nav className="navbar">
      <Link to="/" className="navbar-brand">STREAMBOX</Link>
      <div className="navbar-actions">
        {token && (
          <>
            <span className="user-info">{user?.email}</span>
            <button className="btn-logout" onClick={logout}>Déconnexion</button>
          </>
        )}
      </div>
    </nav>
  );
}
