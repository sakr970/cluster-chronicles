import jenkins.model.*
import hudson.security.*
import hudson.model.User

println('--> create_admin.groovy running')

def user = System.getenv('JENKINS_ADMIN_USER') ?: 'admin'
def pass = System.getenv('JENKINS_ADMIN_PASSWORD') ?: 'admin'

println("Ensuring admin user exists: ${user}")

def instance = Jenkins.get()

// If the user already exists, do nothing
def existing = User.getById(user, false)
if (existing != null) {
  println("User ${user} already exists, skipping creation")
} else {
  // Create a new Hudson private realm and user
  def hudsonRealm = new HudsonPrivateSecurityRealm(false)
  hudsonRealm.createAccount(user, pass)
  instance.setSecurityRealm(hudsonRealm)

  def strategy = new hudson.security.FullControlOnceLoggedInAuthorizationStrategy()
  strategy.setAllowAnonymousRead(false)
  instance.setAuthorizationStrategy(strategy)

  instance.save()
  println("Admin user ${user} created")
}
