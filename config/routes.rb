Rails.application.routes.draw do
  root "exams#new"
  resources :categories, :questions
  resources :feedbacks, except: :new
  resources :exam_questions, only: :update do
    get :review, on: :member
  end
  resources :exams, except: [:edit, :update] do
    member do
      get :start
      get :go
    end
  end
  resources :sessions, only: [:new, :create]
  get "admin", to: "exams#index"
  get "login", to: "sessions#new"
  delete "logout", to: "sessions#destroy"
end
