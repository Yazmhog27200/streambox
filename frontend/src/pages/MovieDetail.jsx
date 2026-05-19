import { useState, useEffect } from 'react';
import { useParams, Link } from 'react-router-dom';
import api from '../services/api';

export default function MovieDetail() {
  const { id } = useParams();
  const [movie, setMovie] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [selectedRating, setSelectedRating] = useState(null);
  const [ratingMsg, setRatingMsg] = useState('');

  useEffect(() => {
    setLoading(true);
    api.getMovie(id)
      .then(setMovie)
      .catch(() => setError('Film introuvable'))
      .finally(() => setLoading(false));
  }, [id]);

  const handleRate = async (score) => {
    setSelectedRating(score);
    try {
      await api.rateMovie(id, score);
      setRatingMsg('Note enregistrée !');
    } catch {
      setRatingMsg('Erreur lors de la notation');
    }
  };

  if (loading) return <div className="loading">Chargement...</div>;
  if (error) return (
    <div className="error-page">
      <p>{error}</p>
      <Link to="/" className="btn-primary" style={{ textDecoration: 'none', padding: '10px 24px' }}>
        Retour au catalogue
      </Link>
    </div>
  );

  return (
    <div className="detail-page">
      <Link to="/" className="detail-back">← Retour au catalogue</Link>
      <div className="detail-hero">
        <img src={movie.poster_url} alt={movie.title} className="detail-poster" />
        <div>
          <h1 className="detail-title">{movie.title}</h1>
          <div className="detail-badges">
            {movie.genre && <span className="badge accent">{movie.genre}</span>}
            {movie.release_year && <span className="badge">{movie.release_year}</span>}
            {movie.duration_min && <span className="badge">{movie.duration_min} min</span>}
            <span className="badge">★ {parseFloat(movie.avg_rating || movie.rating).toFixed(1)}</span>
            {movie.director && <span className="badge">Dir. {movie.director}</span>}
          </div>
          <p className="detail-description">{movie.description}</p>
          <div className="rating-section">
            <h3>Votre note</h3>
            <div className="rating-stars">
              {[1,2,3,4,5,6,7,8,9,10].map((s) => (
                <button
                  key={s}
                  className={`star-btn ${selectedRating === s ? 'selected' : ''}`}
                  onClick={() => handleRate(s)}
                >
                  {s}
                </button>
              ))}
            </div>
            {ratingMsg && <p style={{ marginTop: '0.75rem', fontSize: '0.875rem', color: '#4caf50' }}>{ratingMsg}</p>}
          </div>
        </div>
      </div>
    </div>
  );
}
