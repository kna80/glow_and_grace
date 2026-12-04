ActiveAdmin.register Ingredient do
  permit_params :name

  menu priority: 4

  index do
    selectable_column
    id_column
    column :name
    column :created_at
    actions
  end

  filter :name

  form do |f|
    f.inputs "Ingredient Details" do
      f.input :name
    end

    f.actions
  end
end
