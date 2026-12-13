// Shared device-list fetch with refresh, used by Dashboard and Devices.

import { useCallback, useEffect, useRef, useState } from 'react';
import { api } from './api';
import { useAuth } from './auth';

export function useDevices() {
  const { token, business } = useAuth();
  const [snapshot, setSnapshot] = useState({ scope: '', devices: null, error: null });
  const requestId = useRef(0);
  const businessId = business?.business_uid;
  const scope = `${businessId ?? ''}:${token ?? ''}`;

  const refresh = useCallback(async () => {
    const request = ++requestId.current;
    setSnapshot({ scope, devices: null, error: null });
    if (!businessId || !token) {
      setSnapshot({ scope, devices: [], error: null });
      return;
    }
    try {
      const result = await api.devicesList(businessId, token);
      if (request === requestId.current) setSnapshot({ scope, devices: result, error: null });
    } catch (e) {
      if (request === requestId.current) {
        setSnapshot({ scope, devices: [], error: e.message });
      }
    }
  }, [token, businessId, scope]);

  useEffect(() => {
    refresh();
    return () => { requestId.current++; };
  }, [refresh]);

  const current = snapshot.scope === scope ? snapshot : { devices: null, error: null };
  return { devices: current.devices, error: current.error, refresh };
}
