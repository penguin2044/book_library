# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
require 'net/http'
require 'json'

puts "=" * 60
puts "Starting seed process..."
puts "=" * 60

# Clear existing data
puts "\nClearing existing data..."
WorkSubject.destroy_all
Edition.destroy_all
Work.destroy_all
Author.destroy_all
Subject.destroy_all
puts "✓ Database cleared"

# Helper method to fetch data from Open Library
def fetch_from_api(url)
  uri = URI(url)
  response = Net::HTTP.get(uri)
  JSON.parse(response)
rescue StandardError => e
  puts "  ✗ Error fetching from #{url}: #{e.message}"
  nil
end

# Fetch works from Open Library Search API
def fetch_works(query, limit = 10)
  encoded_query = URI.encode_www_form_component(query)
  url = "https://openlibrary.org/search.json?q=#{encoded_query}&limit=#{limit}"
  data = fetch_from_api(url)
  data ? data['docs'] : []
end

# Fetch editions for a work
def fetch_editions(work_key)
  url = "https://openlibrary.org#{work_key}/editions.json"
  data = fetch_from_api(url)
  data ? data['entries'] : []
end

# DATA SOURCE 1 & 2: Open Library API
# Fetch books from different genres
puts "\n" + "=" * 60
puts "DATA SOURCE 1 & 2: Open Library API"
puts "=" * 60

genres = [ 'fantasy', 'science fiction', 'mystery', 'thriller', 'romance' ]
total_works = 0
total_editions = 0

genres.each do |genre|
  puts "\nFetching #{genre} books..."
  works_data = fetch_works(genre, 10)

  works_data.first(10).each do |work_data|
    next unless work_data['key'] && work_data['title']

    # Get or create author
    author_name = work_data['author_name']&.first || "Unknown Author"
    author_key = work_data['author_key']&.first

    author = Author.find_or_create_by(ol_id: author_key) do |a|
      a.name = author_name
      a.bio = "Author of #{work_data['title']}"
    end

    # Create work
    work = Work.create(
      title: work_data['title'],
      first_publish_year: work_data['first_publish_year'],
      ol_id: work_data['key'],
      author: author
    )

    if work.persisted?
      total_works += 1
      puts "  ✓ Created: #{work.title}"

      # Add subjects
      subjects = work_data['subject']&.first(3) || []
      subjects.each do |subject_name|
        subject = Subject.find_or_create_by(name: subject_name)
        WorkSubject.find_or_create_by(work: work, subject: subject)
      end

      # Fetch editions
      editions_data = fetch_editions(work_data['key'])

      editions_data.first(2).each do |edition_data|
        next unless edition_data['title']

        edition = Edition.create(
          title: edition_data['title'],
          isbn: edition_data['isbn_13']&.first || edition_data['isbn_10']&.first,
          publisher: edition_data['publishers']&.first,
          publish_date: edition_data['publish_date'],
          pages: edition_data['number_of_pages'],
          ol_id: edition_data['key'],
          work: work
        )

        total_editions += 1 if edition.persisted?
      end

      # Be nice to the API
      sleep(0.3)
    else
      puts "  ✗ Failed: #{work.errors.full_messages.join(', ')}"
    end
  end
end

# DATA SOURCE 3: Manual/Hardcoded Data (backup if API fails)
if Work.count < 10
  puts "\n" + "=" * 60
  puts "DATA SOURCE 3: Backup Manual Data"
  puts "=" * 60

  backup_author = Author.create(name: "J.K. Rowling", bio: "British author")
  backup_work = Work.create(
    title: "Harry Potter and the Philosopher's Stone",
    first_publish_year: 1997,
    author: backup_author
  )
  Edition.create(title: "Harry Potter UK Edition", isbn: "9780747532699", work: backup_work, pages: 223)
  Edition.create(title: "Harry Potter US Edition", isbn: "9780590353403", work: backup_work, pages: 309)

  fantasy = Subject.find_or_create_by(name: "Fantasy")
  WorkSubject.create(work: backup_work, subject: fantasy)

  puts "✓ Added backup data"
end

# Final count
puts "\n" + "=" * 60
puts "SEED COMPLETE!"
puts "=" * 60
puts "Authors:         #{Author.count}"
puts "Works:           #{Work.count}"
puts "Editions:        #{Edition.count}"
puts "Subjects:        #{Subject.count}"
puts "Work-Subjects:   #{WorkSubject.count}"
puts "TOTAL ROWS:      #{Author.count + Work.count + Edition.count + Subject.count + WorkSubject.count}"
puts "=" * 60

# Show sample data
puts "\nSample Author:"
author = Author.first
if author
  puts "  Name: #{author.name}"
  puts "  Works: #{author.works.count}"
end

puts "\nSample Work:"
work = Work.first
if work
  puts "  Title: #{work.title}"
  puts "  Author: #{work.author.name}"
  puts "  Editions: #{work.editions.count}"
  puts "  Subjects: #{work.subjects.pluck(:name).join(', ')}"
end
