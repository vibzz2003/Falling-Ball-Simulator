import UIKit
import CoreMotion
import AVFoundation
import AudioToolbox

class ViewController: UIViewController, UICollisionBehaviorDelegate {
    
    private var ball: UIView!
    private var animator: UIDynamicAnimator!
    private var gravityBehavior: UIGravityBehavior!
    private var collisionBehavior: UICollisionBehavior!
    private var ballBehavior: UIDynamicItemBehavior!
    
    private let motionManager = CMMotionManager()
    
    private let feedbackGenerator = UIImpactFeedbackGenerator(style: .medium)
    private var bounceSound: SystemSoundID = 0
    
    private var startButton: UIButton!
    private var timerLabel: UILabel!
    private var gameTimer: Timer?
    private var elapsedTime: TimeInterval = 0
    
    private var isGameActive = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        
        SetupBall()
        SetupPhysics()
        SetupSound()
        StartMotionUpdates()
//        SetupUI()
    }
    
    private func SetupBall() {
        let size: CGFloat = 40
        ball = UIView(frame: CGRect(x: view.bounds.midX - size/2,
                                    y: view.bounds.midY - size/2,
                                    width: size, height: size))
        ball.backgroundColor = .systemGreen
        ball.layer.cornerRadius = size / 2
        view.addSubview(ball)
    }
    
    private func SetupPhysics() {
        animator = UIDynamicAnimator(referenceView: view)
        
        gravityBehavior = UIGravityBehavior(items: [ball])
        gravityBehavior.magnitude = 5.0
        animator.addBehavior(gravityBehavior)
        
        collisionBehavior = UICollisionBehavior(items: [ball])
        collisionBehavior.translatesReferenceBoundsIntoBoundary = true
        collisionBehavior.collisionDelegate = self
        animator.addBehavior(collisionBehavior)
        
        ballBehavior = UIDynamicItemBehavior(items: [ball])
        ballBehavior.elasticity = 0.7
        ballBehavior.resistance = 0.0
        ballBehavior.friction = 0.0
        ballBehavior.allowsRotation = true
        animator.addBehavior(ballBehavior)
    }
    
    private func StartMotionUpdates() {
        guard motionManager.isDeviceMotionAvailable else { return }
        
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] (motion, error) in
            guard let self = self, let gravity = motion?.gravity else { return }
            
            let multiplier: CGFloat = 3.0
            let x = CGFloat(gravity.x) * multiplier
            let y = CGFloat(-gravity.y) * multiplier
            
            self.gravityBehavior.gravityDirection = CGVector(dx: x, dy: y)
        }
    }
    
    
    private func SetupSound() {
        if let soundURL = Bundle.main.url(forResource: "bounce", withExtension: "wav") {
            AudioServicesCreateSystemSoundID(soundURL as CFURL, &bounceSound)
        } else {
            bounceSound = 1104
        }
    }
    
    func collisionBehavior(_ behavior: UICollisionBehavior,
                           beganContactFor item: UIDynamicItem,
                           withBoundaryIdentifier identifier: NSCopying?,
                           at p: CGPoint) {
        
        feedbackGenerator.impactOccurred()
        
        AudioServicesPlaySystemSound(bounceSound)
        
        if isGameActive {
            GameOver()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        motionManager.stopDeviceMotionUpdates()
    }
    
    private func SetupUI() {
        timerLabel = UILabel()
        timerLabel.text = "0.0s"
        timerLabel.textColor = .white
        timerLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 24, weight: .bold)
        timerLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(timerLabel)
        
        startButton = UIButton(type: .system)
        startButton.setTitle("START", for: .normal)
        startButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 22)
        startButton.setTitleColor(.white, for: .normal)
        startButton.backgroundColor = .systemBlue
        startButton.layer.cornerRadius = 10
        startButton.translatesAutoresizingMaskIntoConstraints = false
        startButton.addTarget(self, action: #selector(StartGame), for: .touchUpInside)
        view.addSubview(startButton)
        
        NSLayoutConstraint.activate([
            timerLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            timerLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            startButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -30),
            startButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            startButton.widthAnchor.constraint(equalToConstant: 120),
            startButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }
    
    @objc private func StartGame() {
        ResetGame()
        isGameActive = true
        startButton.isHidden = true
        
        gravityBehavior.magnitude = 5.0
        StartMotionUpdates()
        
        gameTimer = Timer.scheduledTimer(timeInterval: 0.1,
                                         target: self,
                                         selector: #selector(UpdateTimer),
                                         userInfo: nil,
                                         repeats: true)
    }
    
    private func ResetGame() {
        elapsedTime = 0
        timerLabel.text = "0.0s"
        ball.center = view.center
        animator.updateItem(usingCurrentState: ball)
    }
    
    @objc private func UpdateTimer() {
        elapsedTime += 0.1
        timerLabel.text = String(format: "%.1fs", elapsedTime)
    }
    
    private func GameOver() {
        isGameActive = false
        startButton.isHidden = false
        gravityBehavior.magnitude = 0.0
        motionManager.stopDeviceMotionUpdates()
        gameTimer?.invalidate()
        
        let alert = UIAlertController(title: "Game Over",
                                      message: "You lasted \(String(format: "%.1f", elapsedTime)) seconds!",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
