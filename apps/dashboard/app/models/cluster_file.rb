# frozen_string_literal: true

# ClusterFile is a class representing a file on a file system belonging to a cluster.
class ClusterFile
  attr_reader :path, :cluster, :file_adapter

  delegate :basename, :descend, :parent, :join, :to_s, to: :path

  def initialize(path, cluster)
    # accepts both String and Pathname
    # avoids converting to Pathname in every function
    @path = Pathname.new(path)
    @cluster = cluster
    begin
      @file_adapter = cluster.file_adapter
    rescue StandardError => e
      Rails.logger.info("#{e}\n#{e.backtrace.join("\n")}")
    end
  end

  def raise_if_cant_access_directory_contents; end

  def directory?
    file_adapter.directory?(path)
  end

  def ls
    file_adapter.ls(path).sort_by { |p| p[:directory] ? 0 : 1 }
  end

  def can_download_as_zip?(timeout: Configuration.file_download_dir_timeout,
                           download_directory_size_limit: Configuration.file_download_dir_max)
    [false, 'Downloading files as zip is currently not supported']
  end

  def editable?
    file_adapter.editable?(path)
  end

  def read(&block)
    file_adapter.read(path, &block)
  end

  def touch
    file_adapter.touch(path)
  end

  def mkdir
    file_adapter.mkdir(path)
  end

  def write(content)
    file_adapter.write(path, content)
  end

  def handle_upload(tempfile)
  end

  def size
    file_adapter.size(path)
  end

  def mime_type
    file_adapter.mime_type(path)
  end

  # allow implicit conversion to String
  def to_str
    to_s
  end
end
