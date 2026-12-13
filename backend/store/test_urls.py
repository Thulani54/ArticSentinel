from django.urls import include, path

urlpatterns = [path('api/store/', include('store.urls'))]
