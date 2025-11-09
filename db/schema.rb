# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2025_11_09_181133) do
  create_table "authors", force: :cascade do |t|
    t.text "bio"
    t.string "birth_date"
    t.datetime "created_at", null: false
    t.string "name"
    t.string "ol_id"
    t.datetime "updated_at", null: false
  end

  create_table "editions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "isbn"
    t.string "ol_id"
    t.integer "pages"
    t.string "publish_date"
    t.string "publisher"
    t.string "title"
    t.datetime "updated_at", null: false
    t.integer "work_id", null: false
    t.index ["work_id"], name: "index_editions_on_work_id"
  end

  create_table "subjects", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "work_subjects", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "subject_id", null: false
    t.datetime "updated_at", null: false
    t.integer "work_id", null: false
    t.index ["subject_id"], name: "index_work_subjects_on_subject_id"
    t.index ["work_id"], name: "index_work_subjects_on_work_id"
  end

  create_table "works", force: :cascade do |t|
    t.integer "author_id", null: false
    t.datetime "created_at", null: false
    t.integer "first_publish_year"
    t.string "ol_id"
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["author_id"], name: "index_works_on_author_id"
  end

  add_foreign_key "editions", "works"
  add_foreign_key "work_subjects", "subjects"
  add_foreign_key "work_subjects", "works"
  add_foreign_key "works", "authors"
end
