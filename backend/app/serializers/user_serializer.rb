class UserSerializer
  def initialize(user) = @user = user

  def as_json(*)
    @user.slice(:id, :email, :full_name, :locale, :role)
  end
end
