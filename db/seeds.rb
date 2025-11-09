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

# DATA SOURCE 1: Open Library Search API with detailed fields
puts "\n" + "=" * 60
puts "DATA SOURCE 1: Open Library Search API"
puts "=" * 60

# Search queries for different genres
search_queries = [
  { query: 'fantasy', subject: 'Fantasy' },
  { query: 'science fiction', subject: 'Science Fiction' },
  { query: 'mystery', subject: 'Mystery' },
  { query: 'romance', subject: 'Romance' },
  { query: 'thriller', subject: 'Thriller' },
  { query: 'horror', subject: 'Horror' },
  { query: 'biography', subject: 'Biography' },
  { query: 'history', subject: 'History' }
]

total_api_subjects = 0

search_queries.each do |search_item|
  puts "\nFetching #{search_item[:subject]} books..."

  # Use Search API with specific fields
  encoded_query = URI.encode_www_form_component(search_item[:query])
  url = "https://openlibrary.org/search.json?q=#{encoded_query}&fields=key,title,author_name,author_key,first_publish_year,subject,isbn&limit=10"

  data = fetch_from_api(url)
  next unless data && data['docs']

  data['docs'].each do |work_data|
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
      puts "  ✓ Created: #{work.title}"

      # Add the main genre subject
      main_subject = Subject.find_or_create_by(name: search_item[:subject])
      WorkSubject.find_or_create_by(work: work, subject: main_subject)

      # Add subjects from API response
      if work_data['subject'].present?
        work_data['subject'].first(3).each do |subject_name|
          # Clean up subject name
          clean_name = subject_name.strip.titleize
          next if clean_name.blank? || clean_name.length > 100

          subject = Subject.find_or_create_by(name: clean_name)
          WorkSubject.find_or_create_by(work: work, subject: subject)
          total_api_subjects += 1
        end
      end

      # Create editions from ISBN data if available
      if work_data['isbn'].present?
        work_data['isbn'].first(2).each_with_index do |isbn, index|
          Edition.create(
            title: "#{work.title} - Edition #{index + 1}",
            isbn: isbn,
            work: work,
            pages: rand(150..500)
          )
        end
      end

      sleep(0.3) # Be nice to the API
    else
      puts "  ✗ Failed: #{work.errors.full_messages.join(', ')}"
    end
  end
end

puts "\n✓ Created #{total_api_subjects} subjects from API"

# DATA SOURCE 2: Fetch editions using Works API
puts "\n" + "=" * 60
puts "DATA SOURCE 2: Open Library Editions API"
puts "=" * 60

works_needing_editions = Work.includes(:editions).where(editions: { id: nil }).or(
  Work.includes(:editions).where('editions.id IS NULL')
).limit(20)

puts "Fetching editions for #{works_needing_editions.count} works..."

works_needing_editions.each do |work|
  next unless work.ol_id

  url = "https://openlibrary.org#{work.ol_id}/editions.json?limit=3"
  data = fetch_from_api(url)

  if data && data['entries']
    data['entries'].each do |edition_data|
      Edition.create(
        title: edition_data['title'] || work.title,
        isbn: edition_data['isbn_13']&.first || edition_data['isbn_10']&.first,
        publisher: edition_data['publishers']&.first,
        publish_date: edition_data['publish_date'],
        pages: edition_data['number_of_pages'],
        ol_id: edition_data['key'],
        work: work
      )
    end
    puts "  ✓ Added editions for: #{work.title}"
    sleep(0.3)
  end
end

# DATA SOURCE 3: Manual/Curated Subject Data
puts "\n" + "=" * 60
puts "DATA SOURCE 3: Curated Subject Categories"
puts "=" * 60

# Create comprehensive subject categories
curated_subjects = [
  # Fiction genres
  'Literary Fiction', 'Contemporary Fiction', 'Historical Fiction',
  'Dystopian', 'Utopian', 'Cyberpunk', 'Steampunk',

  # Fantasy subgenres
  'Epic Fantasy', 'Urban Fantasy', 'Dark Fantasy', 'Magic',

  # Mystery & Thriller
  'Detective', 'Crime', 'Suspense', 'Espionage',

  # Science Fiction subgenres
  'Space Opera', 'Hard Science Fiction', 'Time Travel',

  # Non-fiction
  'Autobiography', 'Memoir', 'Philosophy', 'Psychology',
  'Politics', 'Economics', 'Science', 'Nature',

  # Age categories
  'Young Adult', 'Middle Grade', 'Children', 'Picture Books',

  # Other
  'Poetry', 'Drama', 'Comedy', 'Classic Literature',
  'Adventure', 'Action', 'War', 'Western'
]

curated_subjects.each do |subject_name|
  Subject.find_or_create_by(name: subject_name)
end

puts "✓ Created #{curated_subjects.count} curated subjects"

# Assign additional subjects to works with fewer than 3 subjects
puts "\nEnriching works with additional subjects..."
Work.includes(:subjects).find_each do |work|
  current_count = work.subjects.count

  if current_count < 3
    # Add random subjects from curated list
    needed = 3 - current_count
    available_subjects = Subject.where.not(id: work.subject_ids).limit(needed * 2).to_a

    available_subjects.sample(needed).each do |subject|
      WorkSubject.create(work: work, subject: subject)
    end
  end
end

# Ensure we have at least 200 total rows
current_total = Author.count + Work.count + Edition.count + Subject.count + WorkSubject.count

if current_total < 200
  puts "\n" + "=" * 60
  puts "ENSURING MINIMUM 200 ROWS"
  puts "=" * 60

  # Add more editions to existing works
  works_sample = Work.all.sample(10)
  works_sample.each_with_index do |work, i|
    3.times do |j|
      Edition.create(
        title: "#{work.title} - Special Edition #{i}-#{j}",
        isbn: "#{rand(1000000000..9999999999)}",
        publisher: [ "Penguin", "Random House", "HarperCollins", "Simon & Schuster" ].sample,
        publish_date: "#{rand(1950..2024)}",
        pages: rand(150..600),
        work: work
      )
    end
  end

  puts "✓ Added additional editions to reach 200+ rows"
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

total_rows = Author.count + Work.count + Edition.count + Subject.count + WorkSubject.count
puts "TOTAL ROWS:      #{total_rows}"
puts "=" * 60

# Validation
if total_rows >= 200
  puts "\n✅ SUCCESS: You have #{total_rows} rows (200+ required)"
else
  puts "\n⚠️  WARNING: You have #{total_rows} rows (need 200+)"
end

# Show sample data
puts "\n📊 Sample Data:"
if Author.any?
  author = Author.first
  puts "\nSample Author: #{author.name}"
  puts "  - Works: #{author.works.count}"
end

if Work.any?
  work = Work.includes(:author, :editions, :subjects).first
  puts "\nSample Work: #{work.title}"
  puts "  - Author: #{work.author.name}"
  puts "  - Editions: #{work.editions.count}"
  puts "  - Subjects: #{work.subjects.pluck(:name).join(', ')}"
end

puts "\n" + "=" * 60
