Rails.application.routes.draw do
  get "pages/about"
  get "editions/show"
  get "subjects/index"
  get "subjects/show"
  get "authors/index"
  get "authors/show"
  get "works/index"
  get "works/show"
  get "works/search"
  # Root path
  root "works#index"

  # Resource routes
  resources :works, only: [ :index, :show ]
  resources :authors, only: [ :index, :show ]
  resources :subjects, only: [ :index, :show ]
  resources :editions, only: [ :show ]

  # Search
  get "search", to: "works#search"

  # About page
  get "about", to: "pages#about"
end
