import axios from 'axios';

const client = axios.create({ baseURL: '/api' });

client.interceptors.request.use((config) => {
  const token = localStorage.getItem('token');
  if (token) config.headers.Authorization = `Bearer ${token}`;
  return config;
});

client.interceptors.response.use(
  (res) => res.data,
  (err) => {
    if (err.response?.status === 401) {
      localStorage.removeItem('token');
      localStorage.removeItem('user');
      window.location.href = '/login';
    }
    return Promise.reject(err.response?.data || err);
  }
);

const api = {
  login: (email, password) => client.post('/auth/login', { email, password }),
  register: (name, email, password) => client.post('/auth/register', { name, email, password }),
  getMovies: (page = 1, limit = 12, genre = null) =>
    client.get('/movies', { params: { page, limit, ...(genre && { genre }) } }),
  getMovie: (id) => client.get(`/movies/${id}`),
  rateMovie: (id, score) => client.post(`/movies/${id}/ratings`, { score }),
};

export default api;
