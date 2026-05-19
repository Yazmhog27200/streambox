import { useState, useEffect } from 'react';
import api from '../services/api';
import MovieCard from '../components/MovieCard';

const GENRES = ['All', 'Action', 'Animation', 'Biography', 'Crime', 'Drama', 'Sci-Fi'];

export default function Catalog() {
  const [movies, setMovies] = useState([]);
  const [pagination, setPagination] = useState({ page: 1, pages: 1, total: 0 });
  const [genre, setGenre] = useState(null);
  const [page, setPage] = useState(1);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    setLoading(true);
    setError('');
    api.getMovies(page, 12, genre)
      .then((data) => {
        setMovies(data.movies);
        setPagination(data.pagination);
      })
      .catch(() => setError('Erreur lors du chargement des films'))
      .finally(() => setLoading(false));
  }, [page, genre]);

  const handleGenre = (g) => {
    setGenre(g === 'All' ? null : g);
    setPage(1);
  };

  return (
    <div className="catalog-page">
      <div className="catalog-header">
        <h1>Catalogue</h1>
        <div className="genre-filter">
          {GENRES.map((g) => (
            <button
              key={g}
              className={`genre-btn ${(g === 'All' && !genre) || g === genre ? 'active' : ''}`}
              onClick={() => handleGenre(g)}
            >
              {g}
            </button>
          ))}
        </div>
      </div>

      {loading && <div className="loading">Chargement...</div>}
      {error && <div className="error-msg">{error}</div>}

      {!loading && !error && (
        <>
          <div className="movies-grid">
            {movies.map((m) => <MovieCard key={m.id} movie={m} />)}
          </div>
          {pagination.pages > 1 && (
            <div className="pagination">
              <button onClick={() => setPage((p) => p - 1)} disabled={page <= 1}>
                ← Précédent
              </button>
              <span>Page {page} / {pagination.pages} — {pagination.total} films</span>
              <button onClick={() => setPage((p) => p + 1)} disabled={page >= pagination.pages}>
                Suivant →
              </button>
            </div>
          )}
        </>
      )}
    </div>
  );
}
