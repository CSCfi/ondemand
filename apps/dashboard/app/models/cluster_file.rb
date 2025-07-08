# frozen_string_literal: true

require 'rclone_util'

# ClusterFile is a class representing a file on a file system belonging to a cluster.
class ClusterFile
  attr_reader :path, :cluster, :file_adapter

  delegate :basename, :descend, :parent, :join, :to_s, to: :path

  def initialize(path, cluster)
    @path = Pathname.new(path)
    @cluster = OODClusters[cluster]
    raise StandardError, "No such cluster for ClusterFile: #{cluster}" unless @cluster

    @file_adapter = @cluster.file_adapter
  end

  def remote_type
    'cluster'
  end

  def raise_if_cant_access_directory_contents; end

  def directory?
    file_adapter.directory?(path)
  end

  def ls
    file_adapter.ls(path).select do |stats|
      valid_encoding = stats[:name].to_s.valid_encoding?
      Rails.logger.warn("Not showing file '#{stats[:name]}' because it is not a UTF-8 filename.") unless valid_encoding
      valid_encoding
    end.sort_by { |p| p[:directory] ? 0 : 1 }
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
    # Start a transfer that moves the Rack tempfile to the cluster.
    transfer = ClusterTransfer.build(
      action:   'mv',
      files:    { tempfile.path => path.to_s },
      src_fs:   RcloneUtil::LOCAL_FS_NAME,
      dest_fs:  cluster.id.to_s,
      tempfile: tempfile
    )
    transfer.tap(&:perform_later)
  end

  def size
    file_adapter.size(path)
  end

  def mime_type
    file_adapter.mime_type(path)
  end

  def to_str
    to_s
  end
end
