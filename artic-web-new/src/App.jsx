import { lazy, Suspense } from 'react';
import { Spinner } from './components/bits';
import { Navigate, Route, Routes } from 'react-router-dom';
import Layout from './components/Layout';
import { useAuth } from './auth';
const Login = lazy(() => import('./pages/Login'));
const Dashboard = lazy(() => import('./pages/Dashboard'));
const Devices = lazy(() => import('./pages/Devices'));
const DeviceDetail = lazy(() => import('./pages/DeviceDetail'));
const Performance = lazy(() => import('./pages/Performance'));
const Units = lazy(() => import('./pages/Units'));
const Communication = lazy(() => import('./pages/Communication'));
const Alerts = lazy(() => import('./pages/Alerts'));
const Maintenance = lazy(() => import('./pages/Maintenance'));
const Reports = lazy(() => import('./pages/Reports'));
const Control = lazy(() => import('./pages/Control'));
const Access = lazy(() => import('./pages/Access'));
const Settings = lazy(() => import('./pages/Settings'));
const PlatformAdmin = lazy(() => import('./pages/PlatformAdmin'));
const shopPage = name => lazy(() => import('./pages/store/Shop').then(m => ({ default: m[name] })));
const adminPage = name => lazy(() => import('./pages/store/StoreAdmin').then(m => ({ default: m[name] })));
const ShopLayout = shopPage('ShopLayout'), StoreHome = shopPage('StoreHome'), StorePage = shopPage('StorePage'), ProductPage = shopPage('ProductPage');
const CartPage = shopPage('CartPage'), CheckoutPage = shopPage('CheckoutPage'), OrderPage = shopPage('OrderPage'), MyOrders = shopPage('MyOrders');
const StoreOrders = adminPage('StoreOrders'), StoreOrder = adminPage('StoreOrder'), StoreProducts = adminPage('StoreProducts'), StoreSettings = adminPage('StoreSettings');

function RequireAuth({ children }) {
  const { auth } = useAuth();
  return auth ? children : <Navigate to="/login" replace />;
}

export default function App() {
  return (
    <Suspense fallback={<Spinner />}><Routes>
      <Route
        path="/admin/login"
        element={<Login admin />}
      />
      <Route path="/admin/*" element={<PlatformAdmin />} />
      <Route
        path="/login"
        element={<Login />}
      />
      {/* Public shop: no sign-in needed. */}
      <Route path="/store" element={<ShopLayout />}>
        <Route index element={<StoreHome />} />
        <Route path="cart" element={<CartPage />} />
        <Route path="checkout" element={<CheckoutPage />} />
        <Route path="orders" element={<MyOrders />} />
        <Route path="order/:reference" element={<OrderPage />} />
        <Route path=":slug" element={<StorePage />} />
        <Route path=":slug/p/:id" element={<ProductPage />} />
      </Route>
      <Route
        element={
          <RequireAuth>
            <Layout />
          </RequireAuth>
        }
      >
        <Route path="/" element={<Dashboard />} />
        <Route path="/devices" element={<Devices />} />
        <Route path="/devices/:id" element={<DeviceDetail />} />
        <Route path="/performance" element={<Performance />} />
        <Route path="/units" element={<Units />} />
        <Route path="/communication" element={<Communication />} />
        <Route path="/alerts" element={<Alerts />} />
        <Route path="/maintenance" element={<Maintenance />} />
        <Route path="/reports" element={<Reports />} />
        <Route path="/control" element={<Control />} />
        <Route path="/access" element={<Access />} />
        <Route path="/roles" element={<Access />} />
        <Route path="/settings" element={<Settings />} />
        <Route path="/store-admin" element={<StoreOrders />} />
        <Route path="/store-admin/orders/:reference" element={<StoreOrder />} />
        <Route path="/store-admin/products" element={<StoreProducts />} />
        <Route path="/store-admin/settings" element={<StoreSettings />} />
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes></Suspense>
  );
}
